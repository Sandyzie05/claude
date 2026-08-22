#!/usr/bin/env bash
# Format + lint the file that was just written/edited.
# Input: JSON on stdin shaped like {"tool_input": {"file_path": "..."}}
# Anything printed to stdout is meant to be surfaced back to the agent.
set -euo pipefail

input="$(cat)"
file="$(printf '%s' "$input" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null || echo "")"

[ -z "$file" ] && exit 0
[ ! -f "$file" ] && exit 0

case "$file" in
  */node_modules/*|*/.venv/*|*/venv/*|*/dist/*|*/build/*|*/.git/*) exit 0 ;;
  *.lock|*.min.js|*.min.css|*.png|*.jpg|*.svg|*.pdf) exit 0 ;;
esac

size=$(wc -c <"$file" 2>/dev/null || echo 0)
[ "$size" -gt 1048576 ] && exit 0

ext="${file##*.}"
case "$ext" in
  py)
    if command -v ruff >/dev/null 2>&1; then
      ruff format "$file" >/dev/null 2>&1 || true
      if ! ruff check --fix "$file" >/dev/null 2>&1; then
        out=$(ruff check "$file" 2>&1 | head -20)
        [ -n "$out" ] && echo "ruff: $out"
      fi
    elif command -v black >/dev/null 2>&1; then
      black -q "$file" 2>/dev/null || true
    fi
    ;;
  js|jsx|ts|tsx|json|md|yml|yaml|css|html)
    if command -v prettier >/dev/null 2>&1; then
      prettier --write "$file" >/dev/null 2>&1 || true
    fi
    ;;
  sh|bash)
    if command -v shellcheck >/dev/null 2>&1; then
      out=$(shellcheck -S warning "$file" 2>&1 | head -15)
      [ -n "$out" ] && echo "shellcheck: $out"
    fi
    ;;
esac

exit 0
