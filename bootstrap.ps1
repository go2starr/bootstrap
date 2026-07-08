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

if ($env:BOOTSTRAP_SMOKE -eq "1") {
  Invoke-Smoke
  exit 0
}

Write-Host "bootstrap platform: windows"
Write-Error "real bootstrap flow is not enabled yet; set BOOTSTRAP_SMOKE=1 for VM validation"
exit 2
