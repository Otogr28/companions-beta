<#
  sync.ps1 - Custom Companions BETA modpack sync (for Windows players)
  -------------------------------------------------------------------
  What it does:
    1. Force-updates THIS folder to match the server exactly (fetch + hard
       reset). You launch Minecraft straight from here, so the game rewrites
       config files while you play; a normal "git pull" would then refuse to
       run. The reset only touches files tracked in git (mods, config...).
       Your world/saves, options and logs are left untouched, and your
       personal client settings are kept (see below).
    2. Only if you point it at a SEPARATE instance does it also copy
       "mods"/"config" there. By default it assumes you launch from this
       folder, so there's nothing to copy.

  Your personal settings are preserved across updates:
    - every per-player "*-client" config is kept; only the shared modpack
      files are reset to the server's version.

  How to run:
    - Easiest: double-click  sync.bat  (it calls this script for you).
    - Or in PowerShell, inside this folder:
          powershell -ExecutionPolicy Bypass -File .\sync.ps1

  Using a separate instance instead of launching from here? Pass its path:
          .\sync.ps1 -Instance "C:\path\to\your\instance"
    It's remembered in .sync-target.txt for next time. When copying to a
    separate instance, "mods" is MIRRORED to match the server; add
    -KeepExtraMods to keep your own client-only mods there.
#>

[CmdletBinding()]
param(
    # Path to your Forge 1.20.1 instance (the folder that contains "mods" and "config").
    [string]$Instance,
    # Don't delete mods that aren't in the modpack (keep your own client mods).
    [switch]$KeepExtraMods
)

$ErrorActionPreference = 'Stop'
$repo       = $PSScriptRoot
$targetFile = Join-Path $repo '.sync-target.txt'

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    $msg"  -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "    $msg"  -ForegroundColor Yellow }

# --- locate git -------------------------------------------------------------
$git = (Get-Command git -ErrorAction SilentlyContinue).Source
if (-not $git) {
    $candidate = Join-Path $env:ProgramFiles 'Git\cmd\git.exe'
    if (Test-Path $candidate) { $git = $candidate }
}
if (-not $git) {
    Write-Host "Git is not installed. Run install.ps1 first (or install Git for Windows from https://gitforwindows.org)." -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}

# --- update the repo (force it to match the server) -------------------------
# You launch Minecraft straight from this folder, so the game rewrites tracked
# config files while you play. A plain "git pull" would then refuse to run
# ("local changes would be overwritten"). So we fetch the latest and HARD RESET
# the tracked files to the server's version. This only touches files tracked in
# git (mods, config...) - your world/saves, options, screenshots and logs are
# untracked and are left alone.
#
# Exception: your per-player "*-client" configs (microphone, language, etc.) are
# backed up before the reset and restored after it, so updates never wipe your
# personal settings.
$protectPatterns = @('*-client.toml','*-client.json','*-client.ini','*-client.properties')

Write-Step "Updating the modpack from GitHub..."
& $git -C $repo fetch origin
if ($LASTEXITCODE -ne 0) {
    Write-Warn2 "Couldn't reach GitHub. Check your internet connection and try again."
    Read-Host "Press Enter to close"
    exit 1
}

# 1) Back up your personal client configs before the reset.
$backup    = Join-Path ([System.IO.Path]::GetTempPath()) ("cc-cfg-" + [guid]::NewGuid().ToString('N'))
$configDir = Join-Path $repo 'config'
$saved     = @()
if (Test-Path $configDir) {
    foreach ($pat in $protectPatterns) {
        $found = @(Get-ChildItem -Path $configDir -Recurse -File -Filter $pat -ErrorAction SilentlyContinue)
        foreach ($f in $found) {
            $rel  = $f.FullName.Substring($repo.Length).TrimStart('\','/')
            $dest = Join-Path $backup $rel
            New-Item -ItemType Directory -Path (Split-Path $dest) -Force | Out-Null
            Copy-Item -LiteralPath $f.FullName -Destination $dest -Force
            $saved += $rel
        }
    }
}

# 2) Force this folder to exactly match the server.
$branch = (& $git -C $repo rev-parse --abbrev-ref HEAD 2>$null)
if ($branch) { $branch = $branch.Trim() }
if (-not $branch -or $branch -eq 'HEAD') { $branch = 'master' }
& $git -C $repo reset --hard "origin/$branch"
if ($LASTEXITCODE -ne 0) {
    Write-Warn2 "Couldn't update the modpack files. Tell the admin and send a screenshot of this window."
    if (Test-Path $backup) { Remove-Item -Recurse -Force $backup -ErrorAction SilentlyContinue }
    Read-Host "Press Enter to close"
    exit 1
}

# 3) Restore your personal client configs over the server's versions.
foreach ($rel in $saved) {
    $src = Join-Path $backup $rel
    $dst = Join-Path $repo   $rel
    New-Item -ItemType Directory -Path (Split-Path $dst) -Force | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Force
}
if (Test-Path $backup) { Remove-Item -Recurse -Force $backup -ErrorAction SilentlyContinue }

if ($saved.Count -gt 0) {
    Write-Ok "Modpack up to date ($($saved.Count) of your client settings kept; everything else matches the server)."
} else {
    Write-Ok "Modpack up to date."
}

# --- figure out the target instance ----------------------------------------
# Default workflow: you launch Minecraft straight from THIS folder, so there's
# nothing to copy - the update above already did everything. We only copy into a
# separate instance if you explicitly point us at one (the -Instance param, or a
# saved .sync-target.txt from the old copy-based workflow).
if (-not $Instance -and (Test-Path $targetFile)) {
    $Instance = (Get-Content $targetFile -Raw).Trim()
}

if (-not $Instance) {
    Write-Host ""
    Write-Ok "This folder IS your modpack instance - point your launcher at it (no copy needed)."
    Write-Host ""
    Write-Host "Done! Your modpack is synced. Launch Minecraft (Forge 1.20.1) and play." -ForegroundColor Green
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "Press Enter to close" }
    exit 0
}

$Instance = $Instance.Trim().Trim('"')
if (-not (Test-Path $Instance)) {
    Write-Warn2 "That folder doesn't exist yet. Creating it: $Instance"
    New-Item -ItemType Directory -Path $Instance -Force | Out-Null
}

# If the configured instance is actually THIS folder, there's nothing to copy.
$repoFull = (Resolve-Path $repo).Path.TrimEnd('\', '/')
$instFull = (Resolve-Path $Instance).Path.TrimEnd('\', '/')
if ($repoFull -eq $instFull) {
    Write-Host ""
    Write-Ok "Your instance is this folder - nothing to copy."
    Write-Host "Done! Your modpack is synced. Launch Minecraft (Forge 1.20.1) and play." -ForegroundColor Green
    if ($Host.Name -eq 'ConsoleHost') { Read-Host "Press Enter to close" }
    exit 0
}

# remember it for next time
Set-Content -Path $targetFile -Value $Instance -NoNewline
Write-Ok "Instance: $Instance"

# --- copy mods + config -----------------------------------------------------
function Invoke-Robocopy($src, $dst, [string[]]$flags) {
    # robocopy exit codes 0-7 = success, >=8 = error
    & robocopy $src $dst @flags /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed copying '$src' to '$dst' (code $LASTEXITCODE)" }
    $global:LASTEXITCODE = 0
}

$modsSrc   = Join-Path $repo 'mods'
$configSrc = Join-Path $repo 'config'

Write-Step "Copying mods..."
$modsFlags = if ($KeepExtraMods) { @('/E') } else { @('/MIR') }
Invoke-Robocopy $modsSrc (Join-Path $Instance 'mods') $modsFlags
Write-Ok ($(if ($KeepExtraMods) { "mods updated (your extra mods kept)." } else { "mods mirrored to match the server." }))

if (Test-Path $configSrc) {
    Write-Step "Copying config..."
    Invoke-Robocopy $configSrc (Join-Path $Instance 'config') @('/E')
    Write-Ok "config updated."
}

Write-Host ""
Write-Host "Done! Your modpack is synced. Launch Minecraft (Forge 1.20.1) and play." -ForegroundColor Green
if ($Host.Name -eq 'ConsoleHost') { Read-Host "Press Enter to close" }
