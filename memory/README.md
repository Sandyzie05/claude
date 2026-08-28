# Harness-agnostic memory

Write your project (and global) agent instructions **once**, use them in Claude
Code, Codex, and opencode. The trick: pick one canonical file per scope and
symlink the harness-specific filenames at it.

## Who reads what

| Scope   | Claude Code            | Codex CLI              | opencode                          | Gemini / Copilot                         |
|---------|------------------------|------------------------|-----------------------------------|------------------------------------------|
| Project | `CLAUDE.md`            | `AGENTS.md`            | `AGENTS.md` (falls back to CLAUDE.md) | `GEMINI.md` / `.github/copilot-instructions.md` |
| Global  | `~/.claude/CLAUDE.md`  | `~/.codex/AGENTS.md`   | `~/.config/opencode/AGENTS.md`    | —                                        |

## The canonical files

- **Project:** `AGENTS.md` is canonical (Codex + opencode read it with zero
  config). `CLAUDE.md` becomes a symlink → `AGENTS.md`.
- **Global:** `~/.claude/CLAUDE.md` is canonical. `~/.codex/AGENTS.md` and
  `~/.config/opencode/AGENTS.md` become symlinks → it.

Symlinks at the project level are **relative** (`CLAUDE.md -> AGENTS.md`), so
they survive a repo move and are safe to commit — every clone gets the same
wiring.

## Usage

```bash
# In a repo: make AGENTS.md canonical, link CLAUDE.md at it.
~/RandomIdeasWithAI/claude/bin/memory-sync.sh

# Also wire Gemini + Copilot filenames.
memory-sync.sh --all

# Global: link Codex + opencode global memory at ~/.claude/CLAUDE.md.
memory-sync.sh --global
```

`memory-sync.sh` is safe to re-run and **never overwrites a real file** — if a
harness's file already exists as a real (non-symlink) file, it warns and skips
so you can merge by hand. If a repo started Claude-first (only `CLAUDE.md`
exists), it promotes that file to `AGENTS.md` and links `CLAUDE.md` back at it,
so no content is lost.

## Writing good memory

Use `AGENTS.template.md` as a starting point. Keep it short — it loads every
session. Record the non-obvious: the one doc to read first, the single-source-
of-truth rules, the guardrails, and the conventions that have bitten you. Don't
restate what the code or git history already says.

## Caveats

- **Codex does not auto-discover `SKILL.md` skills** the way Claude Code and
  opencode do. AGENTS.md + the Codex prompts under `../codex/prompts/` cover the
  plan/execute loop for Codex; full skill parity isn't available there.
- Global `~/.codex/AGENTS.md` often already exists (e.g. a permission policy).
  The script will skip it rather than clobber — merge by hand if you want it to
  share the Claude global memory.
