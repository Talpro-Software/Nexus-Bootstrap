#Requires -Version 5
<#
  Xceed365 Nexus - one-shot setup for Kilo Code (Windows).

  Detects and installs git, GitHub CLI, and Kilo; signs you into GitHub; clones or
  updates the shared config into ~/.config/kilo; and stores your NEXUS_API_KEY.
  Safe to re-run (idempotent) - it pulls the latest and skips what's already done.

  Run it:
      powershell -ExecutionPolicy Bypass -File .\setup.ps1
#>
$ErrorActionPreference = 'Stop'

$RepoHttps = 'https://github.com/Talpro-Software/Nexus.git'
$ConfigDir = Join-Path $HOME '.config\kilo'

function Head($m){ Write-Host "`n== $m ==" -ForegroundColor Magenta }
function Step($n,$m){ Write-Host "`n[$n] $m" -ForegroundColor Cyan }
function Info($m){ Write-Host "    $m" -ForegroundColor Gray }
function Good($m){ Write-Host "    [ok] $m" -ForegroundColor Green }
function Warn($m){ Write-Host "    [!]  $m" -ForegroundColor Yellow }
function Have($c){ [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function RefreshPath { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') }

function Install-Winget($id, $name, $cmd) {
  if (-not (Have winget)) {
    Warn "winget not found - install $name manually, then re-run. (Add winget by installing 'App Installer' from the Microsoft Store.)"
    return $false
  }
  Info "installing $name ..."
  try { winget install --id $id -e --source winget --accept-package-agreements --accept-source-agreements | Out-Null } catch {}
  RefreshPath
  return (Have $cmd)
}

Head "Xceed365 Nexus setup"

# 1) Prerequisites: git + GitHub CLI
Step 1 "Prerequisites (git, GitHub CLI)"
if (Have git) { Good "git present" }
elseif (Install-Winget 'Git.Git' 'Git' 'git') { Good "git installed" }
else { throw "git is required and could not be installed automatically." }

if (Have gh) { Good "GitHub CLI present" }
elseif (Install-Winget 'GitHub.cli' 'GitHub CLI' 'gh') { Good "GitHub CLI installed" }
else { Warn "GitHub CLI missing - clone will fall back to Git Credential Manager (browser sign-in)." }

# 2) GitHub sign-in
Step 2 "GitHub sign-in"
$authed = $false
if (Have gh) { try { gh auth status *> $null; $authed = ($LASTEXITCODE -eq 0) } catch { $authed = $false } }
if ($authed) {
  Good "already signed in to GitHub"
} elseif (Have gh) {
  Info "a browser will open - sign in with an account that has access to Talpro-Software/Nexus"
  gh auth login --hostname github.com --git-protocol https --web
  try { gh auth setup-git } catch {}
  Good "signed in"
} else {
  Info "no gh - the clone below will prompt Git Credential Manager to sign in"
}

# 3) Clone / update / back-up the config folder
Step 3 "Config at $ConfigDir"
if (Test-Path (Join-Path $ConfigDir '.git')) {
  Info "existing git checkout found - pulling latest"
  git -C $ConfigDir pull --autostash --rebase
  Good "updated"
} else {
  if (Test-Path $ConfigDir) {
    $bakLeaf = "kilo.bak.$(Get-Date -Format yyyyMMdd-HHmmss)"
    Warn "folder exists but isn't a git checkout - backing it up to $bakLeaf"
    Rename-Item -LiteralPath $ConfigDir -NewName $bakLeaf
  }
  New-Item -ItemType Directory -Force -Path (Split-Path $ConfigDir) | Out-Null
  Info "cloning $RepoHttps"
  git clone $RepoHttps $ConfigDir
  Good "cloned"
}
if (-not (Test-Path (Join-Path $ConfigDir 'kilo.jsonc'))) {
  throw "kilo.jsonc is missing after clone - check that your GitHub account has access to the repo."
}
Good "kilo.jsonc present"

# 4) Gateway key
Step 4 "Gateway key (NEXUS_API_KEY)"
if ($env:NEXUS_API_KEY -or [Environment]::GetEnvironmentVariable('NEXUS_API_KEY','User')) {
  Good "NEXUS_API_KEY already set"
} else {
  $sec = Read-Host "    Paste your NEXUS_API_KEY (input hidden)" -AsSecureString
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  try { $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
  if ([string]::IsNullOrWhiteSpace($key)) {
    Warn "no key entered - set it later, then restart VS Code"
  } else {
    [Environment]::SetEnvironmentVariable('NEXUS_API_KEY', $key, 'User')
    $env:NEXUS_API_KEY = $key
    Remove-Variable key
    Good "stored NEXUS_API_KEY as a User environment variable"
  }
}

# 5) Kilo Code (VS Code extension, else CLI)
Step 5 "Kilo Code"
if (Have code) {
  Info "installing the VS Code extension kilocode.Kilo-Code"
  try { code --install-extension kilocode.Kilo-Code --force | Out-Null; Good "extension installed" }
  catch { Warn "couldn't auto-install - add 'Kilo Code' from the Extensions panel" }
} elseif (Have node) {
  Info "no VS Code on PATH - installing the Kilo CLI"
  try { npm install -g '@kilocode/cli' | Out-Null; Good "kilo CLI installed" }
  catch { Warn "npm install failed - run manually: npm install -g @kilocode/cli" }
} else {
  Warn "no VS Code or Node found. Install VS Code + the 'Kilo Code' extension, or Node 18+ then 'npm i -g @kilocode/cli'."
}

# Done
Head "Done"
Info "Restart VS Code (or open a NEW terminal for the CLI) so NEXUS_API_KEY loads."
Info "You should see the gateway/* models; try /review or switch to the reviewer mode."
Info "Update later: re-run this script, or  git -C `"$ConfigDir`" pull --autostash --rebase"
