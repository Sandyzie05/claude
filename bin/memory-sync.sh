#!/usr/bin/env bash
# memory-sync.sh — one memory file, every harness.
#
# Different coding agents read different filenames for their project/global
# instructions:
#   Claude Code   -> CLAUDE.md            (project)  ~/.claude/CLAUDE.md   (global)
#   Codex CLI     -> AGENTS.md            (project)  ~/.codex/AGENTS.md    (global)
#   opencode      -> AGENTS.md            (project)  ~/.config/opencode/AGENTS.md (global)
#   Gemini CLI    -> GEMINI.md            (project)
#   Copilot       -> .github/copilot-instructions.md (project)
#
# This script makes ONE canonical file the single source of truth and points
# the others at it with symlinks, so you write your project/agent memory once
# and every harness picks it up.
#
#   Project canonical: AGENTS.md   (Codex + opencode read it natively)
#   Global canonical:  ~/.claude/CLAUDE.md
#
# It NEVER clobbers a real (non-symlink) file — it warns and skips so you can
# merge by hand. Symlinks are relative so they survive a repo move and are safe
# to commit.
#
# Usage:
#   memory-sync.sh [PROJECT_DIR]     # default: current dir. Link CLAUDE.md -> AGENTS.md
#   memory-sync.sh --all [DIR]       # also link GEMINI.md + .github/copilot-instructions.md
#   memory-sync.sh --global          # link ~/.codex + ~/.config/opencode global memory
#   memory-sync.sh --help
set -euo pipefail

TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/memory/AGENTS.template.md"

log()  { printf '%s\n' "$*"; }
skip() { printf 'SKIP: %s\n' "$*"; }

# link_to <canonical_basename> <alias_path> [relative_target]
# Create <alias_path> as a symlink to the canonical file. Skip real files.
link_to() {
  local target="$1" alias="$2" reltarget="${3:-$1}"
  if [ -L "$alias" ]; then
    log "already linked: $alias -> $(readlink "$alias")"
    return
  fi
  if [ -e "$alias" ]; then
    skip "$alias exists and is not a symlink — merge into $target by hand, then delete it and re-run."
    return
  fi
  mkdir -p "$(dirname "$alias")"
  ln -s "$reltarget" "$alias"
  log "linked: $alias -> $reltarget"
}

sync_project() {
  local dir="$1" all="$2"
  dir="$(cd "$dir" && pwd)"
  local agents="$dir/AGENTS.md" claude="$dir/CLAUDE.md"

  # Establish the canonical AGENTS.md.
  if [ -f "$agents" ] && [ ! -L "$agents" ]; then
    : # already canonical
  elif { [ -f "$claude" ] && [ ! -L "$claude" ]; } && [ ! -e "$agents" ]; then
    # Repo started Claude-first: promote CLAUDE.md to the canonical AGENTS.md.
    mv "$claude" "$agents"
    log "promoted: CLAUDE.md -> AGENTS.md (now canonical)"
  elif [ ! -e "$agents" ]; then
    if [ -f "$TEMPLATE" ]; then
      cp "$TEMPLATE" "$agents"
      log "created: AGENTS.md from template — edit it with this project's memory."
    else
      printf '# AGENTS.md\n\nProject memory shared across Claude Code, Codex, and opencode.\n' > "$agents"
      log "created: AGENTS.md (minimal stub)"
    fi
  fi

  link_to "AGENTS.md" "$claude"
  if [ "$all" = "1" ]; then
    link_to "AGENTS.md" "$dir/GEMINI.md"
    link_to "AGENTS.md" "$dir/.github/copilot-instructions.md" "../AGENTS.md"
  fi
  log "project memory synced in $dir"
}

sync_global() {
  local canonical="$HOME/.claude/CLAUDE.md"
  if [ ! -f "$canonical" ]; then
    skip "$canonical does not exist — create your global Claude memory first, then re-run --global."
    return
  fi
  # Absolute targets for global links (cross-directory, not co-located).
  link_to "$canonical" "$HOME/.codex/AGENTS.md" "$canonical"
  link_to "$canonical" "$HOME/.config/opencode/AGENTS.md" "$canonical"
  log "global memory synced (canonical: $canonical)"
}

main() {
  local mode="project" all="0" dir="."
  while [ $# -gt 0 ]; do
    case "$1" in
      --global) mode="global" ;;
      --all)    all="1" ;;
      --help|-h) sed -n '2,40p' "$0"; exit 0 ;;
      -*) log "unknown flag: $1"; exit 2 ;;
      *)  dir="$1" ;;
    esac
    shift
  done
  if [ "$mode" = "global" ]; then
    sync_global
  else
    sync_project "$dir" "$all"
  fi
}

main "$@"
