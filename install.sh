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

link skills
link commands
link plugins
link scripts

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
  3. Read README.md for what was intentionally left out and why.
EOF
