#!/bin/sh
set -eu

log() {
  printf '%s\n' "$*"
}

detect_platform() {
  os="$(uname -s 2>/dev/null || echo unknown)"
  case "$os" in
    Darwin) echo macos ;;
    Linux) echo linux ;;
    *) echo "unsupported:$os" ;;
  esac
}

smoke() {
  platform="$(detect_platform)"
  marker="${HOME:-/tmp}/.bootstrap-smoke-ok"
  {
    printf 'platform=%s\n' "$platform"
    printf 'user=%s\n' "${USER:-unknown}"
    date -u '+timestamp=%Y-%m-%dT%H:%M:%SZ'
  } > "$marker"
  log "bootstrap smoke ok: $platform"
  log "marker: $marker"
}

install_prereqs_macos() {
  command -v git >/dev/null 2>&1 || brew install git
  [ -d "/Applications/1Password.app" ] || brew install --cask 1password
  command -v op >/dev/null 2>&1 || brew install --cask 1password-cli
  command -v chezmoi >/dev/null 2>&1 || brew install chezmoi
}

install_prereqs_linux() {
  command -v git >/dev/null 2>&1 || sudo apt-get install -y git

  if [ ! -f /etc/apt/sources.list.d/1password.list ]; then
    curl -sS https://downloads.1password.com/linux/keys/1password.asc |
      sudo gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg
    echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main' |
      sudo tee /etc/apt/sources.list.d/1password.list >/dev/null
    sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22 /usr/share/debsig/keyrings/AC2D62742012EA22
    curl -sS https://downloads.1password.com/linux/debian/debsig/1password.pol |
      sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol >/dev/null
    curl -sS https://downloads.1password.com/linux/keys/1password.asc |
      sudo gpg --dearmor --output /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg
    sudo apt-get update
  fi

  command -v op >/dev/null 2>&1 || sudo apt-get install -y 1password-cli

  # Headless test VMs have no desktop session; only install the desktop app
  # where one is actually present (real personal Linux desktops). A plain
  # SSH/tty login also sets XDG_SESSION_TYPE (e.g. "tty"), so check for a
  # graphical session type specifically rather than any non-empty value.
  case "${XDG_SESSION_TYPE:-}" in
    x11|wayland)
      dpkg -s 1password >/dev/null 2>&1 || sudo apt-get install -y 1password
      ;;
  esac

  command -v chezmoi >/dev/null 2>&1 || {
    mkdir -p "$HOME/.local/bin"
    sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"
  }
}

install_prereqs() {
  case "$1" in
    macos) install_prereqs_macos ;;
    linux) install_prereqs_linux ;;
    *) log "no prereq installer for platform: $1"; exit 1 ;;
  esac
}

op_ready_headless() {
  [ -n "${OP_SERVICE_ACCOUNT_TOKEN:-}" ] || return 1
  if ! op whoami >/dev/null 2>&1; then
    log "1Password service account auth failed"
    exit 1
  fi
  return 0
}

op_ready_interactive() {
  log "Open 1Password, sign in with your account, then enable:"
  log "  Settings > Developer > 'Integrate with 1Password CLI'"
  i=0
  while [ "$i" -lt 60 ]; do
    if op whoami >/dev/null 2>&1; then
      log "1Password CLI authenticated."
      return 0
    fi
    i=$((i + 1))
    sleep 10
  done
  log "Timed out waiting for 1Password sign-in. Re-run bootstrap after signing in."
  return 1
}

ensure_op_auth() {
  op_ready_headless && return 0
  op_ready_interactive
}

fetch_chezmoi_repo() {
  repo_url="${CHEZMOI_REPO_SSH_URL:-}"
  key_ref="${CHEZMOI_DEPLOY_KEY_OP_REF:-}"

  if [ -z "$repo_url" ] || [ -z "$key_ref" ]; then
    log "CHEZMOI_REPO_SSH_URL and CHEZMOI_DEPLOY_KEY_OP_REF must be set to apply a private chezmoi repo; skipping."
    return 0
  fi

  command -v git >/dev/null 2>&1 || { log "git is required"; return 1; }

  key_dir="$(mktemp -d)"
  cleanup_key() { rm -rf "$key_dir"; }
  trap cleanup_key EXIT INT TERM

  ( umask 077; op read "$key_ref" > "$key_dir/deploy_key" )
  chmod 600 "$key_dir/deploy_key"

  GIT_SSH_COMMAND="ssh -i $key_dir/deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$key_dir/known_hosts" \
    chezmoi init --apply "$repo_url"

  cleanup_key
  trap - EXIT INT TERM
}

real_flow() {
  platform="$(detect_platform)"
  log "bootstrap platform: $platform"

  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
  esac

  install_prereqs "$platform"
  ensure_op_auth
  fetch_chezmoi_repo
}

main() {
  if [ "${BOOTSTRAP_SMOKE:-0}" = "1" ]; then
    smoke
    return 0
  fi

  real_flow
}

main "$@"
