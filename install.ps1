<#
  install.ps1 - first-time setup for the Custom Companions BETA modpack (Windows)
  ------------------------------------------------------------------------------
  Run this ONCE. It will:
    1. Install Git for Windows if it's not already installed (via winget,
       or by downloading the official installer).
    2. Create a folder and clone the beta modpack repo into it.
    3. Run sync.ps1 (then point your launcher's instance at this folder and play).

  How to run (you don't even need to download this file first):
    Open PowerShell and paste this one line:

      iwr -useb https://raw.githubusercontent.com/Otogr28/companions-beta/master/install.ps1 | iex

  Or, if you saved the file, run inside its folder:
      powershell -ExecutionPolicy Bypass -File .\install.ps1
#>

[CmdletBinding()]
param(
    # Where to put the modpack folder (it will be created).
    [string]$InstallDir = (Join-Path $env:USERPROFILE 'companionsBeta'),
    [string]$RepoUrl    = 'https://github.com/Otogr28/companions-beta.git'
)

$ErrorActionPreference = 'Stop'
function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    $msg"  -ForegroundColor Green }

function Find-Git {
    $g = (Get-Command git -ErrorAction SilentlyContinue).Source
    if ($g) { return $g }
    $candidate = Join-Path $env:ProgramFiles 'Git\cmd\git.exe'
    if (Test-Path $candidate) { return $candidate }
    return $null
}

# --- 1. Git -----------------------------------------------------------------
Write-Step "Checking for Git..."
$git = Find-Git
if ($git) {
    Write-Ok "Git is already installed: $git"
}
else {
    Write-Ok "Git not found. Installing Git for Windows..."

    $winget = (Get-Command winget -ErrorAction SilentlyContinue).Source
    if ($winget) {
        Write-Ok "Using winget..."
        & winget install --id Git.Git -e --source winget --accept-source-agreements --accept-package-agreements
    }
    else {
        Write-Ok "winget not available - downloading the official installer..."
        $api = 'https://api.github.com/repos/git-for-windows/git/releases/latest'
        $rel = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'companions-beta-installer' }
        $asset = $rel.assets | Where-Object { $_.name -match '64-bit\.exe$' } | Select-Object -First 1
        if (-not $asset) { throw "Could not find the Git for Windows installer. Install it manually from https://gitforwindows.org" }
        $exe = Join-Path $env:TEMP $asset.name
        Write-Ok "Downloading $($asset.name)..."
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $exe
        Write-Ok "Running the installer silently..."
        Start-Process -FilePath $exe -ArgumentList '/VERYSILENT','/NORESTART','/SP-' -Wait
    }

    # Make git usable in THIS session without reopening PowerShell.
    $gitCmd = Join-Path $env:ProgramFiles 'Git\cmd'
    if (Test-Path $gitCmd) { $env:Path = "$gitCmd;$env:Path" }
    $git = Find-Git
    if (-not $git) {
        Write-Host "Git was installed but isn't on PATH yet. Close this window, open PowerShell again, and re-run install.ps1." -ForegroundColor Yellow
        Read-Host "Press Enter to close"
        exit 1
    }
    Write-Ok "Git installed: $git"
}

# --- 2. Clone (or update) the repo -----------------------------------------
Write-Step "Setting up the modpack folder: $InstallDir"
if (Test-Path (Join-Path $InstallDir '.git')) {
    Write-Ok "Already cloned - force-updating to match the server."
    & $git -C $InstallDir fetch origin
    if ($LASTEXITCODE -eq 0) {
        $b = (& $git -C $InstallDir rev-parse --abbrev-ref HEAD 2>$null)
        if ($b) { $b = $b.Trim() }
        if (-not $b -or $b -eq 'HEAD') { $b = 'master' }
        & $git -C $InstallDir reset --hard "origin/$b"
    }
}
else {
    if ((Test-Path $InstallDir) -and (Get-ChildItem $InstallDir -Force | Select-Object -First 1)) {
        throw "Folder '$InstallDir' already exists and isn't empty. Delete it or pick another with: install.ps1 -InstallDir C:\path\you\want"
    }
    & $git clone $RepoUrl $InstallDir
}
if ($LASTEXITCODE -ne 0) { throw "git clone/pull failed." }
Write-Ok "Modpack downloaded."

# --- 3. First sync ----------------------------------------------------------
$sync = Join-Path $InstallDir 'sync.ps1'
if (Test-Path $sync) {
    Write-Step "Running the first sync..."
    & powershell -NoProfile -ExecutionPolicy Bypass -File $sync
}
else {
    Write-Host "sync.ps1 not found in the repo - that's unexpected. Tell the admin." -ForegroundColor Yellow
}

Write-Host "`nAll set! From now on, just run sync.bat (or sync.ps1) in:`n    $InstallDir`nwhenever the admin says there's an update." -ForegroundColor Green
Read-Host "Press Enter to close"
