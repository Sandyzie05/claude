#!/usr/bin/env bash
# Session-start context: a short, stable summary of repo state.
# Keep output SHORT for prompt-cache friendliness.
set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "[session] non-git directory: $(pwd)"
  exit 0
fi

repo="$(basename "$(git rev-parse --show-toplevel)")"
branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo detached)"
ahead_behind="$(git rev-list --left-right --count "@{u}...HEAD" 2>/dev/null || echo "? ?")"
dirty="$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
last_commit="$(git log -1 --pretty=format:'%h %s' 2>/dev/null || true)"

printf '[session] repo=%s branch=%s dirty=%s ahead/behind=%s\n' \
  "$repo" "$branch" "$dirty" "$ahead_behind"
printf '[session] last=%s\n' "$last_commit"
