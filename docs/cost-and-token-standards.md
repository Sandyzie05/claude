# Cost & token-usage standards

Harness-agnostic checklist for keeping agentic coding sessions (Claude Code, opencode,
Codex) cheap and fast. Ranked roughly by effort-to-payoff, highest first. Generalized from
real usage — nothing employer-specific in here, safe for this public repo.

Run `make doctor` first — it checks a few of the concrete failure modes below (dead MCP
servers, unresolved env vars) automatically.

## 1. Let prompt caching work for you

Most providers cache repeated prefix content (system prompt, tool definitions, project
memory, earlier turns in a long session) and charge a fraction of normal input price for a
cache hit. This is automatic — nothing to configure — but a few actions silently blow the
cache away:

- Switching models mid-session
- Running a manual "compact/summarize" step
- Upgrading/restarting the harness

**Not verified:** whether opencode and Codex expose the same cache-hit discount as Claude
Code, and what their cache TTL is. Confirm against your provider's pricing docs before
assuming parity — don't switch models reflexively assuming it's free.

## 2. Know your spend before you optimize

You can't tell if a change helped without a baseline.

- Claude Code: `/cost`, `/context`.
- opencode / Codex: check your provider dashboard, or the harness's own usage command if
  one exists — **verify what your installed version actually exposes**, this repo doesn't
  assume parity.

## 3. Clear context between unrelated tasks

Stale context costs tokens on every subsequent turn. Start a fresh session (or the
harness's equivalent of `/clear`) when switching to unrelated work, instead of continuing
in the same thread indefinitely.

## 4. Default to the cheapest model that gets the job done

Use a smaller/cheaper model as the default and escalate to a stronger one only for hard
architectural or multi-step reasoning tasks. Switching models mid-session resets the
prompt cache (see #1) — factor that into when you switch, not just whether.

## 5. Push verbose work into sub-agents

Keep the main conversation focused; delegate anything that would otherwise dump raw output
(full file reads, long command output, broad exploration) into a sub-agent/background task
so only the *summary* comes back to the main thread. `plan-then-go` and `explore` in this
repo already follow that shape.

**Known gap, not portable everywhere:** Claude Code's forked sub-agents share the parent's
context and prompt cache. opencode's background sub-agents start fresh (see the main
README's compatibility table) — the token-saving *shape* still applies, but the cache
benefit doesn't carry over.

## 6. Audit MCP server / tool overhead

Every configured MCP server costs at minimum a name-string in the tool listing, and can
cost a full schema load if the harness doesn't lazily defer it. Concretely:

- Disable or remove servers you configured once and never actually use.
- Prefer a plain CLI over an MCP wrapper where one exists and does the same job
  (a git/gh/docker CLI call is usually cheaper than round-tripping through an MCP tool).
- If your harness supports on-demand tool-schema loading ("tool search" or equivalent),
  confirm it's active — it cuts MCP overhead sharply with zero server-side changes.
- Periodically re-run `make doctor` — a stale/unreachable MCP server is often invisible
  until something breaks (see `docs/mcp-troubleshooting.md`).

## 7. Turn repeated instructions into skills/commands, not prose

If you catch yourself typing the same multi-paragraph instruction more than once, that's a
skill or command, not a standing prompt. This repo's `opencode/skills/` and
`codex/prompts/` exist for exactly this.

## 8. Keep AGENTS.md / CLAUDE.md skinny

Global and project memory loads on *every* turn. Aim for under ~200 lines; push anything
task-specific into a skill instead (deferred/loaded on demand). See `memory/README.md`.

## 9. Compact/clear deliberately, not reflexively

A manual compact/summarize step also resets the prompt cache (see #1), so the next few
turns cost full price until it rebuilds. Prefer starting a genuinely new session over
compacting a long one, unless you specifically need the continuity a compacted summary
gives you.

## 10. Adjust reasoning/thinking effort if your harness exposes it

Higher effort levels cost more per turn. If your harness lets you tune this (Claude Code:
`effortLevel`), try a lower setting for routine work and reserve the highest setting for
genuinely hard problems.

## 11. Prose/code compression modes

Two small, honest levers already in this repo:

- **`caveman`** (`opencode/skills/caveman/`) — compresses response *prose*, not technical
  content. Debatable value; low-cost to try, easy to turn off ("normal mode").
- **`ponytail`** (`opencode/skills/ponytail/`) — minimizes generated *code*: no speculative
  abstractions, no unrequested scope. Has held up better under independent scrutiny than
  most tools in this category.

Both are self-limiting by design (an "auto-clarity exception" turns them off for
security/data-loss/robustness-critical moments) — see each `SKILL.md`.

## Deliberately not included here

- **Code-intelligence / symbol-graph indexing plugins** (Scout-style tools). Unproven,
  inconsistent ROI in the source material this doc was distilled from, and setup-heavy.
  Not worth porting until there's harness-agnostic evidence it pays for itself.
- **Output-shortening wrappers around raw CLI output** (RTK-style tools). The self-reported
  "gain" numbers for this category tend to overstate savings (they compare against
  un-truncated output, not what the harness would have shown you anyway, and ignore
  cache-rate pricing). Benchmark against your own before/after spend, don't trust a
  bundled dashboard.
