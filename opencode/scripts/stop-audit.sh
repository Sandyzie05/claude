#!/usr/bin/env bash
# End-of-turn audit for leftover work. Exit 2 + stderr is meant to be fed
# back to the agent as "not done yet" feedback (see README for caveats
# about whether your harness actually supports that continuation contract).
set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  exit 0
fi

issues=()

# 1. TODO/FIXME added in the current diff (not pre-existing).
new_todos=$(git diff --unified=0 2>/dev/null | grep -E '^\+.*(TODO|FIXME|XXX)' | head -3 || true)
[ -n "$new_todos" ] && issues+=("Unresolved TODO/FIXME introduced in this change:\n$new_todos")

# 2. Empty function bodies / stub returns (quick heuristic).
stubs=$(git diff --unified=0 2>/dev/null | grep -E '^\+.*(pass[[:space:]]*$|raise NotImplementedError|throw new Error\("Not implemented)' | head -3 || true)
[ -n "$stubs" ] && issues+=("Stub/NotImplemented added:\n$stubs")

# 3. Syntax errors in recently-modified Python files.
if command -v python3 >/dev/null 2>&1; then
  for py in $(git diff --name-only --diff-filter=AM 2>/dev/null | grep '\.py$' | head -5); do
    [ -f "$py" ] || continue
    err=$(python3 -c "import ast,sys; ast.parse(open('$py').read())" 2>&1 || true)
    [ -n "$err" ] && [[ "$err" == *Error* ]] && issues+=("Python syntax error in $py:\n$err")
  done
fi

if [ ${#issues[@]} -gt 0 ]; then
  printf 'stop-audit found incomplete work. Please address and continue:\n' >&2
  for i in "${issues[@]}"; do printf -- '- %b\n' "$i" >&2; done
  exit 2
fi

exit 0
