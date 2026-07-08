# AGENTS.md

Instructions for agents working in this public bootstrap repo.

## Public Repo Safety

- Treat this repository as public by default.
- Do not add sensitive information, including hostnames, private IPs, Tailscale/MagicDNS names, MAC addresses, usernames tied to private machines, password hints, API keys, auth tokens, refresh tokens, cookies, SSH private keys, 1Password secret references that reveal private structure, Windows product keys, or plaintext `.env` values.
- Do not commit private repo names, private clone URLs, deploy keys, machine inventory, or personal infrastructure details unless the user explicitly confirms they are safe to publish.
- Keep examples generic. Use placeholders such as `<private-chezmoi-repo>`, `<test-service-account-token>`, and `<machine-name>`.
- Put private test harnesses, machine inventories, VM details, and secret-backed validation code in a private repository such as `bootstrap-test`, not here.
- Before committing, scan diffs for secrets or sensitive infrastructure details.

## Scope

This repo should contain public, generic bootstrap entrypoints only. Real machine configuration should live in private repos and be fetched after authentication.
