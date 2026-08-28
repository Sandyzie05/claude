#!/usr/bin/env bash
# Symlinks this repo's opencode/ artifacts into ~/.config/opencode/.
# Safe to re-run. Never overwrites a real (non-symlink) file or directory —
# it warns and skips instead, so your own opencode config is never clobbered.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/opencode"
TARGET_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"

mkdir -p "$TARGET_DIR"

link() {
  local name="$1"
  local src="$REPO_DIR/$name"
  local dst="$TARGET_DIR/$name"

  if [ -L "$dst" ]; then
    echo "already linked: $dst"
    return
  fi
  if [ -e "$dst" ]; then
    echo "SKIP: $dst already exists and is not a symlink — merge manually."
    return
  fi
  ln -s "$src" "$dst"
  echo "linked: $dst -> $src"
}

# When the target dir already exists as a real dir (common for skills/, which
# several agents share), link each child individually instead of skipping the
# whole thing. Never clobbers an existing child.
link_contents() {
  local name="$1"
  local src="$REPO_DIR/$name"
  local dst="$TARGET_DIR/$name"
  [ -d "$src" ] || return 0
  mkdir -p "$dst"
  local child cdst
  for child in "$src"/*/; do
    [ -e "$child" ] || continue
    cdst="$dst/$(basename "$child")"
    if [ -L "$cdst" ]; then echo "already linked: $cdst"
    elif [ -e "$cdst" ]; then echo "SKIP: $cdst exists (not a symlink) — merge by hand."
    else ln -s "${child%/}" "$cdst"; echo "linked: $cdst -> ${child%/}"; fi
  done
}

# Link whole dir when absent; fall back to per-child linking when the target
# already exists as a real directory.
link_or_fill() {
  local name="$1"
  local dst="$TARGET_DIR/$name"
  if [ -d "$dst" ] && [ ! -L "$dst" ]; then link_contents "$name"; else link "$name"; fi
}

link_or_fill skills
link_or_fill commands
link_or_fill plugins
link scripts

# --- Codex CLI: link prompt wrappers into ~/.codex/prompts -------------------
# Codex doesn't auto-discover SKILL.md skills; it reads AGENTS.md + custom
# prompts (~/.codex/prompts/*.md, invoked as /name). Link the core
# plan/execute loop there. Same never-clobber rule as above.
CODEX_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/codex"
CODEX_TARGET="${CODEX_HOME:-$HOME/.codex}/prompts"
if [ -d "$CODEX_SRC/prompts" ]; then
  mkdir -p "$CODEX_TARGET"
  for f in "$CODEX_SRC"/prompts/*.md; do
    [ -e "$f" ] || continue
    dst="$CODEX_TARGET/$(basename "$f")"
    if [ -L "$dst" ]; then echo "already linked: $dst"
    elif [ -e "$dst" ]; then echo "SKIP: $dst exists (not a symlink) — merge by hand."
    else ln -s "$f" "$dst"; echo "linked: $dst -> $f"; fi
  done
fi

if [ -e "$TARGET_DIR/opencode.json" ] || [ -e "$TARGET_DIR/opencode.jsonc" ]; then
  echo "SKIP: $TARGET_DIR/opencode.json(c) already exists — manually merge the"
  echo "      'permission' block from $REPO_DIR/opencode.json if you want it."
else
  cp "$REPO_DIR/opencode.json" "$TARGET_DIR/opencode.json"
  echo "copied: $TARGET_DIR/opencode.json (starter config)"
fi

cat <<'EOF'

Done. Next steps:
  1. Run `opencode --version` and check the docs it points to for the exact
     names of the skills/commands/plugins/agent directories — these have
     shifted between opencode releases and across community docs. If
     auto-discovery doesn't pick these up, rename the symlinked folders to
     match what your installed version expects.
  2. Run opencode in any git repo and confirm the skill catalog includes
     things like `commit`, `refactor`, `tdd`, etc.
  3. Codex: confirm `/plan-then-go`, `/explore`, `/commit`, `/review`,
     `/remember` show up (Codex reads ~/.codex/prompts). Verify the prompt
     frontmatter/`$ARGUMENTS` substitution against your Codex version.
  4. Harness-agnostic memory: run `bin/memory-sync.sh` in a repo to link
     CLAUDE.md -> AGENTS.md, or `bin/memory-sync.sh --global` for global
     memory. See memory/README.md.
  5. Read README.md for what was intentionally left out and why.
EOF
