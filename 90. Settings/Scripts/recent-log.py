#!/usr/bin/env python3
"""Read dated Wiki log headings; never infer chronology from physical position.

Only column-zero H2 headings outside leading frontmatter and top-level fences
are entries. Metadata is a consecutive, bare-value block immediately after an
entry heading (blank lines ignored); other content ends that block. This is a
bounded log grammar, not a general Markdown/YAML parser. No writes or caches.
"""

import argparse
import hashlib
import json
import re
import sys
from collections import defaultdict
from datetime import date, datetime
from pathlib import Path


H2 = re.compile(r"^##(?:[ \t]+(.*)|[ \t]*)$")
BRACKET = re.compile(r"^\[(\d{4}-\d{2}-\d{2})\][ \t]+(.+?)[ \t]*\|[ \t]*(.+)$")
LEGACY = re.compile(r"^(\d{4}-\d{2}-\d{2})[ \t]+—[ \t]+(.+)$")
FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
METADATA = re.compile(r"^- (entryId|recordedAt):[ \t]*(.*)$")
IDENTIFIER = re.compile(r"[A-Za-z0-9][A-Za-z0-9._:-]*\Z")
TIMESTAMP = re.compile(
    r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2}(?:\.\d{1,6})?)?"
    r"(?:Z|[+-]\d{2}:\d{2})\Z"
)


def diagnostic(items, code, message, line=None, severity="error"):
    item = {"severity": severity, "code": code, "message": message}
    if line is not None:
        item["line"] = line
    items.append(item)


def heading(value, line, diagnostics):
    value = re.sub(r"[ \t]+#+[ \t]*$", "", value).strip()
    bracket, legacy = BRACKET.fullmatch(value), LEGACY.fullmatch(value)
    if bracket:
        day, operation, title = bracket.groups()
        operation, title = operation.strip(), title.strip()
    elif legacy:
        day, title = legacy.groups()
        operation, title = "legacy", title.strip()
    else:
        if re.match(r"^\[?\d{4}[-/]", value) or (value.startswith("[") and "|" in value):
            diagnostic(diagnostics, "invalid_heading", "Malformed dated H2 heading.", line)
        return None
    try:
        date.fromisoformat(day)
    except ValueError:
        diagnostic(diagnostics, "invalid_date", "Invalid heading calendar date.", line)
        return None
    if not operation or not title:
        diagnostic(diagnostics, "invalid_heading", "Operation and title must be nonempty.", line)
        return None
    return {"date": day, "operation": operation, "title": title, "sourceLine": line}


def entry_metadata(entry, lines, start, end, diagnostics):
    values = {}
    for index in range(start + 1, end):
        value = lines[index].rstrip("\r\n")
        if not value.strip():
            continue
        match = METADATA.fullmatch(value)
        if not match:
            break
        key, value = match.groups()
        if key in values:
            diagnostic(diagnostics, "duplicate_metadata", "Repeated metadata key: " + key, index + 1)
        values.setdefault(key, []).append((value, index + 1))
    # Normalize only surrounding separator blank lines and the final EOL.
    content = lines[start:end]
    while content and not content[-1].strip():
        content = content[:-1]
    digest = hashlib.sha256("".join(content).rstrip("\r\n").encode("utf-8")).hexdigest()
    entry.update(id="sha256:" + digest, identitySource="contentSha256", recordedAt=None)
    entry["_contentHash"] = digest
    if "entryId" in values and len(values["entryId"]) == 1:
        value, line = values["entryId"][0]
        if IDENTIFIER.fullmatch(value):
            entry.update(id=value, identitySource="entryId")
        else:
            diagnostic(diagnostics, "invalid_entry_id", "entryId must be a bare ASCII token (letters, digits, . _ : -).", line)
    if "recordedAt" in values and len(values["recordedAt"]) == 1:
        value, line = values["recordedAt"][0]
        try:
            if not TIMESTAMP.fullmatch(value):
                raise ValueError("Expected ISO8601 timestamp with explicit offset.")
            stamp = datetime.fromisoformat(value.replace("Z", "+00:00"))
            # fromisoformat normalizes offset minutes such as +09:99: reject them.
            if value[-6:-5] in ("+", "-") and (int(value[-5:-3]) > 23 or int(value[-2:]) > 59):
                raise ValueError("Invalid timezone offset.")
        except ValueError:
            diagnostic(diagnostics, "invalid_recorded_at", "recordedAt must be a valid ISO8601 timestamp with offset.", line)
        else:
            if stamp.date().isoformat() != entry["date"]:
                diagnostic(diagnostics, "recorded_at_date_mismatch", "recordedAt local date differs from heading date.", line)
            else:
                entry["recordedAt"] = value
                entry["_timestamp"] = stamp  # Aware datetime comparison normalizes offsets.


def parse_log(text, diagnostics):
    lines = text.splitlines(keepends=True)
    start = 0
    if lines and lines[0].lstrip("\ufeff").rstrip("\r\n") == "---":
        start = next((i + 1 for i in range(1, len(lines)) if lines[i].rstrip("\r\n \t") in ("---", "...")), None)
        if start is None:
            diagnostic(diagnostics, "frontmatter_unclosed", "Leading YAML frontmatter has no closing delimiter.", 1)
            return []
    blocks, fence = [], None
    for index in range(start, len(lines)):
        value = lines[index].rstrip("\r\n")
        if fence:
            char, length, _ = fence
            if re.fullmatch(r" {0,3}" + re.escape(char) + "{" + str(length) + r",}[ \t]*", value):
                fence = None
            continue
        opening = FENCE.fullmatch(value)
        if opening and (opening[1][0] != "`" or "`" not in opening[2]):
            fence = (opening[1][0], len(opening[1]), index + 1)
            continue
        match = H2.fullmatch(value)
        if match:
            blocks.append((index, heading(match[1] or "", index + 1, diagnostics)))
    if fence:
        diagnostic(diagnostics, "unclosed_fence", "Unclosed code fence; recent list is incomplete.", fence[2])
    entries = []
    for position, (start, entry) in enumerate(blocks):
        if entry is None:
            continue
        end = blocks[position + 1][0] if position + 1 < len(blocks) else len(lines)
        entry_metadata(entry, lines, start, end, diagnostics)
        entries.append(entry)
    identities = defaultdict(list)
    for entry in entries:
        identities[entry["id"]].append(entry)
    for identity, matches in identities.items():
        if len(matches) > 1 and any(e["identitySource"] == "entryId" for e in matches):
            diagnostic(diagnostics, "duplicate_entry_id", "Explicit entryId collision: " + identity, min(e["sourceLine"] for e in matches))
    return entries


def select_entries(entries, limit, operation, diagnostics):
    cohorts = defaultdict(list)
    for entry in entries:
        if operation is None or entry["operation"] == operation:
            cohorts[entry["date"]].append(entry)
    matched = sum(map(len, cohorts.values()))
    selected, groups = [], []
    for day in sorted(cohorts, reverse=True):
        if len(selected) >= limit:
            break
        cohort = cohorts[day]
        known = all(entry["recordedAt"] is not None for entry in cohort)
        ordering = "recordedAt-desc-id-asc" if known else "id-asc"
        cohort.sort(key=lambda e: (e["id"], e["_contentHash"]))
        if known:
            cohort.sort(key=lambda e: e["_timestamp"], reverse=True)
        else:
            diagnostic(diagnostics, "unknown_within_day_order", day + ": within-day chronology is unknown; stable ID order used.", severity="warning")
        groups.append({"date": day, "count": len(cohort), "groupOrdering": ordering, "groupChronologyKnown": known})
        for entry in cohort:
            public = {key: value for key, value in entry.items() if not key.startswith("_")}
            public.update(groupOrdering=ordering, groupChronologyKnown=known)
            selected.append(public)
    return {"entries": selected, "groups": groups, "matchedCount": matched,
            "returnedCount": len(selected), "boundaryDate": groups[-1]["date"] if groups else None,
            "boundaryTiesIncluded": len(selected) > limit}


def emit(result, output_format):
    if output_format == "json":
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return
    print("# Recent Wiki operations")
    print("\nRequested: {requestedCount}; returned: {returnedCount}; boundary date: {boundaryDate}; status: {status}.".format(**result))
    if not result["complete"]:
        print("\nWARNING: Malformed or unreadable input; this is not a complete recent list.")
    if result["boundaryTiesIncluded"]:
        print("\nBoundary-date ties included in full; the returned count exceeds the requested limit.")
    for item in result["diagnostics"]:
        print("\n{} [{}]: {}".format(item["severity"].upper(), item["code"], item["message"]))
    for entry in result["entries"]:
        print("\n- [{date}] {operation} | {title} (id: {id}; source line {sourceLine})".format(**entry))


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise ValueError(message)


def main():
    # Keep UTF-8 output even when the console or pipe uses another code page (Windows).
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")
    parser = Parser(description=__doc__)
    parser.add_argument("--limit", type=int, default=5, help="positive entry target; all boundary-date ties are included")
    parser.add_argument("--format", choices=("json", "markdown"), default="json")
    parser.add_argument("--log", type=Path, default=Path(__file__).resolve().parents[2] / "log.md")
    parser.add_argument("--operation", help="exact operation filter; bare-date legacy entries use 'legacy'")
    result = {"schemaVersion": 1, "status": "error", "complete": False, "entries": [], "groups": [],
              "diagnostics": [], "requestedCount": 5, "returnedCount": 0, "matchedCount": 0,
              "totalEntries": 0, "boundaryDate": None, "boundaryTiesIncluded": False, "exitCode": 2}
    output_format = "json"
    try:
        args = parser.parse_args()
        output_format, result["requestedCount"] = args.format, args.limit
        if args.limit < 1 or args.operation is not None and not args.operation.strip():
            raise ValueError("--limit must be positive and --operation must be nonempty.")
    except ValueError as error:
        diagnostic(result["diagnostics"], "usage", str(error))
    else:
        try:
            raw = args.log.read_bytes()
            text = raw.decode("utf-8")
        except (OSError, UnicodeError) as error:
            diagnostic(result["diagnostics"], "read_error", str(error))
        else:
            result["sourceSha256"] = hashlib.sha256(raw).hexdigest()
            entries = parse_log(text, result["diagnostics"])
            result["totalEntries"] = len(entries)
            result.update(select_entries(entries, args.limit, args.operation, result["diagnostics"]))
            malformed = any(d["severity"] == "error" for d in result["diagnostics"])
            result.update(status="malformed" if malformed else "ok", complete=not malformed, exitCode=int(malformed))
    emit(result, output_format)
    return result["exitCode"]


if __name__ == "__main__":
    sys.exit(main())
