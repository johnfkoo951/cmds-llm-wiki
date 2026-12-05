# setup-agent-links.ps1 - Windows version of setup-agent-links.sh.
#
# Recreates the agent dotfolder links that point at the canonical folder
# "90. Settings\94. Agent Settings\{claude,codex,agents}\" and copies the
# machine-local harness files from "...\local-files\" when they are missing.
#
# ZIP extraction and git checkouts with core.symlinks=false turn the links into
# small text files. This script replaces them. It first tries a relative symbolic
# link (needs Developer Mode or an elevated shell) and falls back to a directory
# junction, which needs no special rights. A junction stores an absolute path:
# run the script again after moving the vault folder.
#
# Usage (from the vault root or anywhere), Windows PowerShell 5.1 or PowerShell 7:
#   powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"
#   powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1" -Check
# -Check changes nothing, reports what is wrong, and exits 1 if anything is.
param([switch]$Check)
$ErrorActionPreference = 'Stop'

$Vault = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Vault
$Canon = '90. Settings\94. Agent Settings'

$Links = @(
	@('.claude\commands', "$Canon\claude\commands"),
	@('.claude\hooks',    "$Canon\claude\hooks"),
	@('.codex\commands',  "$Canon\codex\commands"),
	@('.codex\hooks',     "$Canon\codex\hooks"),
	@('.agents\skills',   "$Canon\agents\skills")
)
$LocalFiles = @(
	@('.claude\settings.json', "$Canon\local-files\claude-settings.json"),
	@('.codex\hooks.json',     "$Canon\local-files\codex-hooks.json"),
	@('.codex\config.toml',    "$Canon\local-files\codex-config.toml"),
	@('.gemini\settings.json', "$Canon\local-files\gemini-settings.json")
)
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Problems = 0

function Get-LinkTargetPath($item) {
	# Target is an array in Windows PowerShell 5.1 and a string in PowerShell 7.
	$t = @($item.Target)[0]
	if (-not $t) { return '' }
	$t = [string]$t
	if ($t.StartsWith('\\?\') -or $t.StartsWith('\??\')) { $t = $t.Substring(4) }
	if (-not [System.IO.Path]::IsPathRooted($t)) { $t = Join-Path (Split-Path $item.FullName) $t }
	return [System.IO.Path]::GetFullPath($t)
}

function New-AgentLink([string]$linkAbs, [string]$link, [string]$target, [string]$targetAbs) {
	$parent = Split-Path $linkAbs
	$leaf = Split-Path $linkAbs -Leaf
	$relative = '..\' + $target
	New-Item -ItemType Directory -Force -Path $parent | Out-Null

	# Relative symbolic link, created from the link's parent folder. The redirect
	# stays inside cmd so a refusal never becomes a PowerShell error record.
	$made = $false
	Push-Location $parent
	try {
		$cmdLine = 'mklink /D "' + $leaf + '" "' + $relative + '" >nul 2>&1'
		cmd /c $cmdLine
		if ($LASTEXITCODE -eq 0) { $made = $true }
	} finally {
		Pop-Location
	}
	if ($made -and (Test-Path -LiteralPath $linkAbs -PathType Container)) {
		Write-Host "linked   $link -> $relative"
		return
	}
	if ($made) {
		# The link exists but does not resolve: remove it and use a junction.
		[System.IO.Directory]::Delete($linkAbs)
	}
	New-Item -ItemType Junction -Path $linkAbs -Target $targetAbs | Out-Null
	Write-Host "junction $link -> $targetAbs (no symlink rights; a junction is fine for folders)"
}

foreach ($pair in $Links) {
	$link = $pair[0]; $target = $pair[1]
	$targetAbs = Join-Path $Vault $target
	$linkAbs = Join-Path $Vault $link

	if (-not (Test-Path -LiteralPath $targetAbs -PathType Container)) {
		Write-Warning "MISSING  $target (canonical folder not found)"
		$Problems++; continue
	}

	$item = Get-Item -LiteralPath $linkAbs -Force -ErrorAction SilentlyContinue
	if ($item -and $item.LinkType) {
		$resolved = Get-LinkTargetPath $item
		if ($resolved.TrimEnd('\') -eq $targetAbs.TrimEnd('\')) { Write-Host "ok       $link"; continue }
	}
	if ($Check) {
		Write-Host "FIX      $link (should link to $target)"
		$Problems++; continue
	}

	if ($item -and $item.LinkType) {
		# A link that points somewhere else (for example after the vault moved).
		$item.Delete()
	} elseif ($item -and $item.PSIsContainer) {
		Rename-Item -LiteralPath $linkAbs -NewName "$(Split-Path $link -Leaf)_backup-$Stamp"
		Write-Host "backup   $link -> ${link}_backup-$Stamp (compare with canonical, then delete)"
	} elseif ($item) {
		# A flattened link: a small text file that holds the target path.
		Remove-Item -LiteralPath $linkAbs -Force
	}
	New-AgentLink $linkAbs $link $target $targetAbs
}

# Machine-local harness files: copy the canonical copy when the file is missing.
foreach ($pair in $LocalFiles) {
	$dest = $pair[0]; $src = $pair[1]
	$destAbs = Join-Path $Vault $dest
	$srcAbs = Join-Path $Vault $src

	if (-not (Test-Path -LiteralPath $srcAbs -PathType Leaf)) {
		Write-Warning "MISSING  $src (canonical copy not found)"
		$Problems++; continue
	}
	if (Test-Path -LiteralPath $destAbs -PathType Leaf) {
		$srcHash = (Get-FileHash -LiteralPath $srcAbs).Hash
		$destHash = (Get-FileHash -LiteralPath $destAbs).Hash
		if ($srcHash -eq $destHash) {
			Write-Host "ok       $dest"
		} else {
			Write-Host "note     $dest differs from $src (left as is)"
		}
		continue
	}
	if ($Check) {
		Write-Host "FIX      $dest (missing; copy from $src)"
		$Problems++; continue
	}
	New-Item -ItemType Directory -Force -Path (Split-Path $destAbs) | Out-Null
	Copy-Item -LiteralPath $srcAbs -Destination $destAbs
	Write-Host "copied   $src -> $dest"
}

# In a git work tree the index still holds each link as a symlink entry, so a
# junction shows up as a deleted file. Hide that so "git add -A" cannot remove
# the link entries from the repository.
if ((-not $Check) -and (Test-Path -LiteralPath (Join-Path $Vault '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
	foreach ($pair in $Links) {
		$gitPath = $pair[0].Replace('\', '/')
		$changed = git -C $Vault status --porcelain '--' $gitPath
		if ($changed) {
			git -C $Vault update-index --skip-worktree '--' $gitPath
			if ($LASTEXITCODE -eq 0) { Write-Host "git      skip-worktree $gitPath" }
		}
	}
}

if ($Problems -gt 0) {
	Write-Warning "Done with $Problems problem(s)."
	exit 1
}
Write-Host 'All agent links and local files are in place.'
Write-Host 'Hooks are bash scripts: on Windows they need bash on PATH (Git Bash or WSL).'
