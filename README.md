# bootstrap

Public entrypoints for bootstrapping Mike's machines. This repo must not contain secrets.

## Quick Start

### macOS

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/go2starr/bootstrap/main/bootstrap.sh)"
```

### Linux

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/go2starr/bootstrap/main/bootstrap.sh)"
```

### Windows PowerShell

```powershell
irm https://raw.githubusercontent.com/go2starr/bootstrap/main/bootstrap.ps1 | iex
```

## Smoke Test

The VM test harness uses smoke mode before the real 1Password/chezmoi flow is enabled:

```sh
BOOTSTRAP_SMOKE=1 sh -c "$(curl -fsSL https://raw.githubusercontent.com/go2starr/bootstrap/main/bootstrap.sh)"
```

```powershell
$env:BOOTSTRAP_SMOKE = "1"
irm https://raw.githubusercontent.com/go2starr/bootstrap/main/bootstrap.ps1 | iex
```

Smoke mode is idempotent and writes a marker file:

- Unix: `~/.bootstrap-smoke-ok`
- Windows: `%USERPROFILE%\.bootstrap-smoke-ok`

## Intended Real Flow

1. Detect platform.
2. Install base package manager prerequisites.
3. Install 1Password app and CLI.
4. Authenticate using either interactive desktop integration or `OP_SERVICE_ACCOUNT_TOKEN`.
5. Install chezmoi.
6. Fetch and apply the private chezmoi repo.

Keep private configuration and machine-specific secrets out of this repo.
