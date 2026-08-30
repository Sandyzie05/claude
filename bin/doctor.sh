#!/usr/bin/env bash
# doctor.sh — read-only health check for the failure modes documented in
# docs/mcp-troubleshooting.md and docs/cost-and-token-standards.md.
#
# Never modifies anything. Safe to run anytime, on any machine.
#
# Checks:
#   1. Any configured MCP server that shells out to `docker` — is the daemon up?
#   2. Any `${VAR}` reference in a config file — is that var actually set in
#      *this* process's environment (not just "defined somewhere in an rc file")?
#   3. Rough MCP server count per config file found, so you notice creep.
#   4. Whether a default model is pinned in opencode.json (informational only).
#
# Usage: bin/doctor.sh
set -euo pipefail

warn()  { printf 'WARN:  %s\n' "$*"; }
ok()    { printf 'OK:    %s\n' "$*"; }
info()  { printf 'INFO:  %s\n' "$*"; }

CONFIGS=(
  "${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}/opencode.json"
  "${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}/opencode.jsonc"
  "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/opencode/opencode.json"
  "${CODEX_HOME:-$HOME/.codex}/config.toml"
)

found_any=0
for f in "${CONFIGS[@]}"; do
  [ -f "$f" ] || continue
  found_any=1
  echo "--- $f ---"

  # 1. docker-backed servers
  if grep -q 'docker' "$f" 2>/dev/null; then
    if docker info >/dev/null 2>&1; then
      ok "references docker, and the docker daemon is up"
    else
      warn "references docker but the daemon is NOT running/reachable — any MCP server"
      warn "  wrapping 'docker run' will fail with connection-closed until you start it."
    fi
  fi

  # 2. unresolved env var references, e.g. ${GITHUB_PERSONAL_ACCESS_TOKEN}
  vars="$(grep -oE '\$\{[A-Za-z_][A-Za-z0-9_]*\}' "$f" 2>/dev/null | sed -E 's/\$\{|\}//g' | sort -u || true)"
  if [ -n "$vars" ]; then
    while IFS= read -r v; do
      [ -n "$v" ] || continue
      if [ -n "${!v:-}" ]; then
        ok "\$$v is set in this shell"
      else
        warn "\$$v is referenced in $f but NOT set in this shell — any header/arg using"
        warn "  it will go out empty or literally unexpanded. See docs/mcp-troubleshooting.md."
      fi
    done <<< "$vars"
  fi

  # 3. rough server count (best-effort, not a real parser)
  count="$(grep -cE '"(command|url|type")[[:space:]]*:' "$f" 2>/dev/null || true)"
  [ -n "$count" ] && info "rough server-entry signal count: $count (sanity-check only, not exact)"

  # 4. default model, informational
  model_line="$(grep -m1 -E '"model"\s*:' "$f" 2>/dev/null || true)"
  [ -n "$model_line" ] && info "default model config: $(echo "$model_line" | tr -d ' ')"
  echo
done

if [ "$found_any" -eq 0 ]; then
  info "no opencode/codex config files found in the usual locations — nothing to check."
  info "(looked in: ${CONFIGS[*]})"
fi

echo "Done. See docs/mcp-troubleshooting.md and docs/cost-and-token-standards.md for context."
