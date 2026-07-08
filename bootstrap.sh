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

main() {
  if [ "${BOOTSTRAP_SMOKE:-0}" = "1" ]; then
    smoke
    return 0
  fi

  platform="$(detect_platform)"
  log "bootstrap platform: $platform"
  log "real bootstrap flow is not enabled yet; run with BOOTSTRAP_SMOKE=1 for VM validation"
  exit 2
}

main "$@"
