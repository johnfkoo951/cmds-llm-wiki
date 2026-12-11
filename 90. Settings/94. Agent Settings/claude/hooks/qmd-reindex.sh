#!/usr/bin/env bash
# qmd auto-reindex hook (bash 3.2 compatible).
# post-write.sh calls this with the touched path as $1. When wired directly as a
# PostToolUse hook it reads the JSON payload on stdin (tool_input.file_path).
# Runs `qmd update` + `qmd embed` in the background so the session does not block.
# Queue tickets plus an atomic lock directory collapse burst writes into one run.
# Exits 0 without doing anything when qmd is not installed.

set -euo pipefail

# On-disk spelling of the script folder (see post-write.sh); builtin pwd as fallback.
physical_pwd() { env pwd -P 2>/dev/null || pwd -P; }
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && physical_pwd)"

# The vault root is the nearest parent folder that holds .obsidian.
VAULT="$SCRIPT_DIR"
while [ "$VAULT" != "/" ] && [ ! -d "$VAULT/.obsidian" ]; do
	VAULT="$(dirname "$VAULT")"
done
[ -d "$VAULT/.obsidian" ] || exit 0

# State files. QMD_REINDEX_STATE and QMD_REINDEX_DEBOUNCE_SEC exist for tests.
STATE="${QMD_REINDEX_STATE:-/tmp/qmd-reindex-cmds-llm-wiki}"
LOCK_DIR="$STATE.lock"
QUEUE_DIR="$STATE.queue"
LOG="$STATE.log"
DEBOUNCE_SEC="${QMD_REINDEX_DEBOUNCE_SEC:-8}"

file_path="${1:-}"
if [ -z "$file_path" ]; then
	payload="$(cat 2>/dev/null || true)"
	if command -v jq >/dev/null 2>&1; then
		file_path="$(printf '%s' "$payload" | jq -r '.tool_input.file_path // empty | strings' 2>/dev/null || true)"
	elif command -v python3 >/dev/null 2>&1; then
		file_path="$(printf '%s' "$payload" | python3 -c 'import sys, json
try:
    value = json.load(sys.stdin).get("tool_input", {}).get("file_path", "")
    sys.stdout.write(value if isinstance(value, str) else "")
except Exception:
    pass' 2>/dev/null || true)"
	fi
fi

# Only reindex when a markdown file inside the vault was touched
case "$file_path" in
	"$VAULT"/*.md) ;;
	*) exit 0 ;;
esac

# Skip Inbox changes (pre-ingest staging, not indexed)
case "$file_path" in
	"$VAULT"/00.\ Inbox/*) exit 0 ;;
esac

# Sessions started from a GUI often miss the shell PATH. If qmd is not found,
# put the usual install folders in front of PATH (never replace it).
if ! command -v qmd >/dev/null 2>&1; then
	PATH="$HOME/.bun/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
fi
command -v qmd >/dev/null 2>&1 || exit 0
export PATH

# Every eligible hook event creates one queue ticket. `mkdir` is the atomic
# single-worker gate; concurrent callers leave their tickets for that worker.
umask 077
mkdir -p "$QUEUE_DIR"
mktemp "$QUEUE_DIR/request.XXXXXX" >/dev/null

acquire_lock() {
	if mkdir "$LOCK_DIR" 2>/dev/null; then
		return 0
	fi

	# Reclaim a worker killed with SIGKILL. A just-created lock may briefly have
	# no pid file, so only reclaim pid-less locks after ten minutes.
	owner_pid=""
	[ -f "$LOCK_DIR/pid" ] && owner_pid=$(sed -n '1p' "$LOCK_DIR/pid" 2>/dev/null || true)
	if [ -n "$owner_pid" ] && ! kill -0 "$owner_pid" 2>/dev/null; then
		rm -f "$LOCK_DIR/pid"
		rmdir "$LOCK_DIR" 2>/dev/null || true
	elif [ -z "$owner_pid" ] && [ -n "$(find "$LOCK_DIR" -prune -mmin +10 -print 2>/dev/null)" ]; then
		rmdir "$LOCK_DIR" 2>/dev/null || true
	fi

	mkdir "$LOCK_DIR" 2>/dev/null
}

acquire_lock || exit 0

(
	lock_held=true
	release_lock() {
		if $lock_held; then
			rm -f "$LOCK_DIR/pid"
			rmdir "$LOCK_DIR" 2>/dev/null || true
			lock_held=false
		fi
	}
	trap release_lock EXIT
	trap 'exit 1' HUP INT TERM

	# QMD_EMBED_MODEL is inherited from the environment when the user set one.
	cd "$VAULT"

	ticket_count() {
		find "$QUEUE_DIR" -maxdepth 1 -type f -name 'request.*' -print 2>/dev/null \
			| awk 'END { print NR + 0 }'
	}

	while true; do
		# Wait until the number of queued writes is stable for one debounce window.
		previous=-1
		while true; do
			current=$(ticket_count)
			[ "$current" -gt 0 ] || break
			[ "$current" -ne "$previous" ] || break
			previous=$current
			sleep "$DEBOUNCE_SEC"
		done

		# Snapshot the batch. Tickets created while qmd runs remain for a later pass.
		batch=()
		batch_count=0
		while IFS= read -r ticket; do
			[ -n "$ticket" ] || continue
			batch+=("$ticket")
			batch_count=$((batch_count + 1))
		done < <(find "$QUEUE_DIR" -maxdepth 1 -type f -name 'request.*' -print 2>/dev/null | LC_ALL=C sort)
		if [ "$batch_count" -eq 0 ]; then
			# Release before checking again to avoid a lost wake-up: either this
			# worker reacquires the lock or the concurrent caller owns it.
			current_worker_pid=$(sed -n '1p' "$LOCK_DIR/pid" 2>/dev/null || true)
			release_lock
			pending_count=$(ticket_count)
			if [ "$pending_count" -gt 0 ] && mkdir "$LOCK_DIR" 2>/dev/null; then
				lock_held=true
				[ -n "$current_worker_pid" ] && printf '%s\n' "$current_worker_pid" > "$LOCK_DIR/pid"
				continue
			fi
			exit 0
		fi

		{
			echo "=== $(date -u +%FT%TZ) qmd auto-reindex ($batch_count queued write(s)) ==="
			qmd update 2>&1
			qmd embed 2>&1
			echo "=== done ==="
		} >> "$LOG" 2>&1

		# Remove only the successfully indexed snapshot. On qmd failure, set -e
		# exits through the trap, preserving tickets so the next edit can retry.
		rm -f "${batch[@]}"
	done
) >/dev/null 2>&1 &

worker_pid=$!
printf '%s\n' "$worker_pid" > "$LOCK_DIR/pid"

disown 2>/dev/null || true
exit 0
