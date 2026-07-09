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

The VM test harness uses smoke mode as a lightweight fetch/idempotence check, separate from the real 1Password/chezmoi flow below:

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

## Real Flow

Outside smoke mode, the script:

1. Detects platform.
2. Installs prerequisites (`git`, 1Password app + CLI, chezmoi) idempotently. On Linux, the desktop 1Password app is only installed when a desktop session is detected — headless machines get the CLI only.
3. Authenticates with 1Password, either zero-touch (`OP_SERVICE_ACCOUNT_TOKEN` set — used as-is, no prompt) or interactively (installs the app/CLI, then polls for sign-in and CLI integration to be enabled).
4. Fetches and applies a private chezmoi repo over SSH using a scoped deploy key read from 1Password.

Step 4 requires two environment variables — **there are no defaults baked into this public repo**:

- `CHEZMOI_REPO_SSH_URL` — SSH clone URL of your private chezmoi repo.
- `CHEZMOI_DEPLOY_KEY_OP_REF` — a 1Password secret reference (`op://vault/item/field`) to a read-only deploy key for that repo.

If either is unset, this step is skipped with a message rather than failing — running the public bootstrap command with no configuration is a safe no-op beyond installing prerequisites. The actual vault/item/repo values for testing live only in the private `bootstrap-test` repo, never here.

Keep private configuration and machine-specific secrets out of this repo.
