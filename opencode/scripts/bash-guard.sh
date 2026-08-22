#!/usr/bin/env bash
# Destructive-command guard. Reads a JSON blob on stdin shaped like
# {"tool_input": {"command": "..."}} and exits 2 (blocked) if the command
# matches a known-destructive pattern. Fail-open on any internal error.
set -o pipefail 2>/dev/null || true

input="$(perl -e 'use IO::Select; my $s=IO::Select->new(\*STDIN); local $/=undef; print <STDIN> if $s->can_read(1);' 2>/dev/null || true)"
[ -z "$input" ] && exit 0

cmd="$(printf '%s' "$input" | /usr/bin/python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
ti = d.get("tool_input") or {}
c = ti.get("command") or d.get("command") or d.get("shell_command") or ""
if isinstance(c, list):
    c = " ".join(str(x) for x in c)
print(c)
' 2>/dev/null || true)"

[ -z "$cmd" ] && exit 0

patterns=(
  # Filesystem — destructive rm
  'rm[[:space:]]+-rf?[[:space:]]+/($|[^t])'
  'rm[[:space:]]+-rf?[[:space:]]+~'
  'rm[[:space:]]+-rf?[[:space:]]+\$HOME'

  # Kubernetes — any mutation
  'kubectl[[:space:]]+apply'
  'kubectl[[:space:]]+delete'
  'kubectl[[:space:]]+rollout[[:space:]]+restart'
  'kubectl[[:space:]]+scale'
  'kubectl[[:space:]]+patch'
  'kubectl[[:space:]]+drain'
  'kubectl[[:space:]]+cordon'

  # Helm — any mutation
  'helm[[:space:]]+(upgrade|install|uninstall|rollback|delete)'

  # ArgoCD — any mutation
  'argocd[[:space:]]+app[[:space:]]+(sync|delete|set|patch|rollback|terminate-op)'

  # Terraform — any mutation
  'terraform[[:space:]]+(apply|destroy)'
  'terraform[[:space:]]+state[[:space:]]+rm'

  # Vault — any mutation
  'vault[[:space:]]+(delete|kv[[:space:]]+delete|kv[[:space:]]+destroy)'

  # Git — force operations and hard resets (any branch)
  'git[[:space:]]+push[[:space:]]+.*--force'
  'git[[:space:]]+push[[:space:]]+-f([[:space:]]|$)'
  'git[[:space:]]+reset[[:space:]]+--hard[[:space:]]+origin'

  # SQL — schema destruction
  'DROP[[:space:]]+(TABLE|DATABASE|SCHEMA)'
  'TRUNCATE[[:space:]]+TABLE'

  # AWS — bucket destruction
  'aws[[:space:]]+s3[[:space:]]+rb[[:space:]]+.*--force'

  # Fork bomb
  ':\(\)\{[[:space:]]*:\|:'
)

for p in "${patterns[@]}"; do
  if printf '%s' "$cmd" | grep -Eqi "$p" 2>/dev/null; then
    echo "bash-guard: BLOCKED (matched '$p')" >&2
    echo "Command: $cmd" >&2
    echo "If you genuinely need this, run it directly outside the agent." >&2
    exit 2
  fi
done

if printf '%s' "$cmd" | grep -Eqi 'curl[[:space:]]+.*\|[[:space:]]*(sh|bash)' 2>/dev/null; then
  echo "bash-guard: WARN — piping curl to shell. Review URL carefully." >&2
fi

exit 0
