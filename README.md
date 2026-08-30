# claude → opencode portability kit

This repo is a **general-purpose** extract of my Claude Code setup (`~/.claude/skills`,
`~/.claude/commands`, `~/.claude/hooks`), reshaped for [opencode](https://opencode.ai) so I can
use it on a machine that only has opencode installed (no Claude Code, no Anthropic account).

It intentionally does **not** contain anything specific to my employer's infrastructure
(Kubernetes/ArgoCD/Vault/GitLab-CI conventions, internal repo names, internal MCP servers) or
any credentials. This repo is public — keep it that way when adding to it.

## What's in here

```
opencode/
  skills/      general-purpose skills (SKILL.md folders) — code review, refactor, tdd,
               test-gen, sql, db-schema, docs, commit, diagnose, security-review, ponytail,
               ui-ux-pro-max (reference), etc.
  commands/    Custom slash commands (explore, plan-then-go, remember, branch-context)
  plugins/     opencode plugin shims that call into scripts/ on tool-execute / session events
  scripts/     The actual bash logic (destructive-command guard, format/lint-on-save,
               session summary, stop-time TODO/stub audit) — same logic as my Claude Code
               hooks, minus anything work-specific
  opencode.json  Minimal starter config (permission block)
codex/
  prompts/     Codex custom prompts (/plan-then-go, /explore, /commit, /review, /remember) —
               Codex doesn't auto-discover SKILL.md, so the core plan/execute loop is exposed
               as prompts instead.
memory/        Harness-agnostic memory: one canonical file per project (AGENTS.md), symlinked
               to each harness's expected filename. README.md + AGENTS.template.md.
docs/
  cost-and-token-standards.md  Harness-agnostic checklist for keeping sessions cheap
                                (caching, model choice, MCP overhead, skills over prose, etc.)
  mcp-troubleshooting.md       Runbook for the two most common ways a local MCP server
                                silently breaks (missing daemon dependency, unresolved env var).
  local-ai-observability.md    Runbook for adding LiteLLM + Jaeger + Prometheus + Grafana in
                                front of a native Ollama/opencode setup (architecture, design
                                trade-offs, setup steps, gotchas, open gaps).
bin/
  memory-sync.sh  Sets up the memory symlinks (project or --global). Never clobbers a real file.
  doctor.sh       Read-only health check for the failures docs/mcp-troubleshooting.md covers.
install.sh   Symlinks opencode/{skills,commands,plugins,scripts} into ~/.config/opencode/ and
             codex/prompts/* into ~/.codex/prompts/.
Makefile     `make help` for the short names of everything above.
```

## Setup on a new machine (opencode only, no Claude Code)

```bash
git clone https://github.com/Sandyzie05/claude.git ~/claude-portable
cd ~/claude-portable
make install      # same as ./install.sh
```

`install.sh` (and `make install`) only ever creates **symlinks** and never overwrites a real
file — if `~/.config/opencode/opencode.json` etc. already exists, it tells you to merge by hand
instead of clobbering it.

Then open opencode in any project and confirm skills show up (e.g. ask it to use `commit` or
`refactor`).

Run `make help` any time for the full list of shortcuts (`install`, `memory-sync`,
`memory-sync-global`, `doctor`, `scrub-check`) — see below for what each one does.

## Harness-agnostic memory (Claude Code + Codex + opencode)

Write your project/agent instructions once and have every harness read them.
Each tool looks for a different filename; the fix is one canonical file plus
symlinks:

| Scope   | Claude Code           | Codex CLI            | opencode                          |
|---------|-----------------------|----------------------|-----------------------------------|
| Project | `CLAUDE.md`           | `AGENTS.md`          | `AGENTS.md` (falls back to CLAUDE.md) |
| Global  | `~/.claude/CLAUDE.md` | `~/.codex/AGENTS.md` | `~/.config/opencode/AGENTS.md`    |

Canonical files: **`AGENTS.md`** per project, **`~/.claude/CLAUDE.md`** global.

```bash
make memory-sync          # in a repo: link CLAUDE.md -> AGENTS.md (creates AGENTS.md if missing)
make memory-sync-all      # also link GEMINI.md + .github/copilot-instructions.md
make memory-sync-global   # link ~/.codex + ~/.config/opencode global memory -> ~/.claude/CLAUDE.md
```

(equivalently: `bin/memory-sync.sh`, `bin/memory-sync.sh --all`, `bin/memory-sync.sh --global`)

Project symlinks are relative and safe to commit. The script never overwrites a
real file (it warns and skips), and if a repo only has `CLAUDE.md` it promotes
that to `AGENTS.md` without losing content. See `memory/README.md`.

## Cost & token-usage standards

`docs/cost-and-token-standards.md` is a harness-agnostic checklist (prompt caching, model
choice, MCP overhead, skinny memory files, when to compact vs. start fresh, and the
`caveman`/`ponytail` skills already in this repo) for keeping sessions cheap — distilled
from real usage, nothing employer-specific.

If something's actually broken rather than just expensive — an MCP server won't connect,
or connects but every call 400s — check `docs/mcp-troubleshooting.md` first. Both common
failure modes it covers (a server that shells out to a daemon that isn't running; a header
built from an env var that was never actually set in the harness's environment) are things
`make doctor` checks automatically:

```bash
make doctor
```

It's read-only — it only reports, never changes anything.

## Why this needed real porting work, not just a copy-paste

opencode and Claude Code share more than expected, but not everything:

| Feature | Status | Notes |
|---|---|---|
| Skills (`SKILL.md`) | **Free** | opencode natively reads `.claude/skills` too, but this repo ports them into opencode's own `skills/` dir so it works with zero Claude Code compatibility shims present. |
| `CLAUDE.md` / global instructions | **Ported** | Handled by `bin/memory-sync.sh`: one canonical `AGENTS.md` per project (read by Codex + opencode), with `CLAUDE.md` symlinked at it for Claude Code. See the memory section above. |
| Codex CLI skills (`SKILL.md`) | **Partial** | Codex does not auto-discover `SKILL.md`. The core plan/execute loop is exposed as Codex prompts under `codex/prompts/` (`/plan-then-go`, `/explore`, `/commit`, `/review`, `/remember`); full skill parity isn't available on Codex. |
| Codex custom prompts | **Ported** | `install.sh` links `codex/prompts/*.md` into `~/.codex/prompts/`. Verify `$ARGUMENTS` substitution + frontmatter against your Codex version. |
| MCP servers | **Not included** | All the MCP servers in my Claude config are work-internal (k8s, GitLab, Confluence/Jira, Workfront hub) or point to work-only paths. Add your own personal MCP servers under `mcp` in `opencode.json` on each machine. |
| Slash commands | **Ported** | Only the generic ones (`explore`, `plan-then-go`, `remember`, `branch-context`). Rewrote `$1` → `$ARGUMENTS` and dropped Claude-only `allowed-tools` frontmatter (opencode scopes tool access per-agent, not per-command). |
| Hooks | **Ported as plugin shims, partially unverified** | Claude Code hooks are declarative shell commands in `settings.json`. opencode only exposes hooks through JS/TS plugins with a different event set. See caveats below — some of this needs to be verified against a real opencode install; I wrote it from documentation, not from a working test. |
| Per-prompt injection (`UserPromptSubmit`) | **Not portable** | No opencode plugin event fires on every user turn. Replaced with a manual `branch-context` command instead of an automatic hook. |
| Plan mode | **Free** | opencode has its own read-only `plan` agent, functionally similar. |
| Background/forked subagents | **Not portable** | Claude Code's `fork` shares full conversation context + prompt cache with a background agent. opencode's background subagents start fresh. Nothing to port — just a real capability gap. |
| Scheduled/cron agents | **Not portable** | No equivalent. Use OS-level `cron`/`launchd` calling `opencode run` non-interactively if you need this. |

## Hook → plugin caveats (read before relying on these)

The four files in `opencode/plugins/` are best-effort ports written from opencode's documentation
and third-party examples, **not verified against a live opencode session**. Before trusting them:

1. **`bash-guard.ts`** — there's an open opencode issue reporting that `tool.execute.before`
   does not intercept tool calls made by *subagents*, only the primary agent. If true on your
   installed version, this guard is not a complete safety net — verify before relying on it for
   anything you actually care about.
2. **`format-lint.ts`** — assumes the write/edit tool's argument is named `filePath`. Confirm
   this against your opencode version; if wrong, the plugin silently no-ops (fails open).
3. **`session-start.ts`** — Claude Code auto-injects a `SessionStart` hook's stdout into the
   model's context. It is **not confirmed** that opencode's `session.created` event does the
   same — as shipped this only logs to your terminal, it may not reach the model at all.
4. **`stop-audit.ts`** — Claude Code's `Stop` hook can force another turn (exit code 2). There's
   no confirmed opencode equivalent for "reject idle, keep working" — `session.idle` is the
   closest event but isn't confirmed to support blocking. Treat this as a notification only.

Also: opencode's exact directory names for commands/plugins/agents have appeared as both
singular and plural across different doc sources I found (`command` vs `commands`, `plugin` vs
`plugins`). `install.sh` uses the plural forms (`commands/`, `plugins/`) per opencode's own
config docs — if auto-discovery doesn't pick them up on your installed version, check
`opencode --help` / current docs and rename.

## What was deliberately left out

- Everything tied to work infrastructure: `argo`, `kubernetes`, `vault-debug`,
  `fix-argocd-appsets`, `gitlab-pipeline-mr-monitor`, `sandbox-configure`, `helm-review`, all
  `sre-*` skills, and the `ship-it` / `diff-services` / `fix-appset` / `new-service` /
  `vault-fix` / `gitops-sync` / `pipeline-babysit` commands (all reference an internal repo
  layout and internal MCP servers).
- `code-review-sre` — excluded because it hard-depends on
  `~/.cursor/skills/sre-orchestrator/references/shared-rules.md`, which isn't self-contained
  without the excluded SRE bundle.
- All MCP server configs (see table above) — add personal ones per machine.
- Claude Code marketplace plugins (`code-review`, `claude-md-management`, `skill-creator`,
  `github`, `datadog`) — these ship as bundled marketplace packages, not plain skill folders, so
  they weren't mechanically portable in this pass. Worth revisiting individually later.
- The "speckit" self-improvement automation referenced in the original `session-env.sh` /
  `stop-audit.sh` hooks — it's a separate personal system with its own dependencies
  (`.specify/`, a daemon, `scripts/self-improve.sh`) that wasn't in scope here.

## Updating this repo later

This is a one-way personal sync, not a two-way tool. When you improve a skill/command/hook on
the work laptop and want it here too: re-copy the specific file, run `make scrub-check` (adjust
the pattern in the `Makefile` for your own employer's specific terms/repo names first), then
commit and push. Pull on the personal laptop and re-run `make install` (symlinks mean you
usually don't even need to re-run it unless a new top-level file was added).
