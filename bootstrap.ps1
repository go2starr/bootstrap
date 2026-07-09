$ErrorActionPreference = "Stop"

function Invoke-Smoke {
  $marker = Join-Path $HOME ".bootstrap-smoke-ok"
  @(
    "platform=windows"
    "user=$env:USERNAME"
    "timestamp=$((Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ"))"
  ) | Set-Content -Path $marker -Encoding UTF8
  Write-Host "bootstrap smoke ok: windows"
  Write-Host "marker: $marker"
}

function Install-IfMissing($Id) {
  if (-not (winget list --id $Id -e 2>$null | Select-String -Quiet $Id)) {
    winget install --id $Id -e --accept-source-agreements --accept-package-agreements --silent
  }
}

function Install-Prereqs {
  Install-IfMissing "Git.Git"
  Install-IfMissing "AgileBits.1Password"
  Install-IfMissing "AgileBits.1Password.CLI"
  Install-IfMissing "twpayne.chezmoi"

  # winget-installed binaries may not be on PATH in this process yet.
  $machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $env:Path = "$machinePath;$userPath"
}

function Test-OpAuth {
  try {
    op whoami *>$null
    return $true
  } catch {
    return $false
  }
}

function Wait-OpAuthHeadless {
  if (-not $env:OP_SERVICE_ACCOUNT_TOKEN) { return $false }
  if (-not (Test-OpAuth)) {
    Write-Host "1Password service account auth failed"
    exit 1
  }
  return $true
}

function Wait-OpAuthInteractive {
  Write-Host "Open 1Password, sign in with your account, then enable:"
  Write-Host "  Settings > Developer > 'Integrate with 1Password CLI'"
  for ($i = 0; $i -lt 60; $i++) {
    if (Test-OpAuth) {
      Write-Host "1Password CLI authenticated."
      return $true
    }
    Start-Sleep -Seconds 10
  }
  Write-Host "Timed out waiting for 1Password sign-in. Re-run bootstrap after signing in."
  return $false
}

function Wait-OpAuth {
  if (Wait-OpAuthHeadless) { return }
  Wait-OpAuthInteractive | Out-Null
}

function Get-ChezmoiRepo {
  $repoUrl = $env:CHEZMOI_REPO_SSH_URL
  $keyRef = $env:CHEZMOI_DEPLOY_KEY_OP_REF

  if (-not $repoUrl -or -not $keyRef) {
    Write-Host "CHEZMOI_REPO_SSH_URL and CHEZMOI_DEPLOY_KEY_OP_REF must be set to apply a private chezmoi repo; skipping."
    return
  }

  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git is required"
  }

  $keyDir = Join-Path $env:TEMP ("bootstrap-key-" + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $keyDir | Out-Null
  try {
    $keyFile = Join-Path $keyDir "deploy_key"
    (op read $keyRef) | Set-Content -Path $keyFile -NoNewline -Encoding ascii
    icacls $keyFile /inheritance:r /grant:r "$($env:USERNAME):(R)" | Out-Null

    $env:GIT_SSH_COMMAND = "ssh -i `"$keyFile`" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=`"$keyDir\known_hosts`""
    chezmoi init --apply $repoUrl
  } finally {
    Remove-Item Env:\GIT_SSH_COMMAND -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $keyDir -ErrorAction SilentlyContinue
  }
}

function Invoke-RealFlow {
  Write-Host "bootstrap platform: windows"
  Install-Prereqs
  Wait-OpAuth
  Get-ChezmoiRepo
}

if ($env:BOOTSTRAP_SMOKE -eq "1") {
  Invoke-Smoke
  exit 0
}

Invoke-RealFlow
