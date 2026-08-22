---
name: skill-builder
description: >
  Build, lint, audit, and secure agent skills for balanced context usage — neither
  bloated nor starved. Classifies skills as orchestrator, executor, or hybrid;
  generates a Context Contract (including output contracts and security fields);
  delegates draft and evals to skill-creator; runs a data-driven linter covering
  bloat, starvation, and security patterns; and can self-improve by adding new
  patterns. Use when the user says "build a skill", "create a skill", "audit this
  skill", "fix this skill", "skill uses too many tokens", "skill is missing context",
  "check skill security", or "skill is missing output contracts".
allowed-tools: Read Write Edit Bash(chmod:*) Bash(bash:*) Bash(find:*) Bash(grep:*) Bash(ls:*) Agent
---

# Skill Builder

Reference: [CONTEXT_RULES.md](CONTEXT_RULES.md) | Linter: [lint.sh](lint.sh)

Works with any agent platform (Claude Code, Cursor, OpenAI Assistants, etc.).

## Modes

Detect from `$ARGUMENTS`:
- No args or "build …"  → **Build** a new skill
- "audit <path>"        → **Audit** an existing skill (mechanical + semantic)
- "fix <path>"          → **Fix** (rewrite) a skill to pass audit
- "learn <description>" → **Learn** a new pattern from an incident or observation

---

## Build Mode

1. **Capture Context Contract first** (ask once, before any drafting):
   - What task does this skill perform? Does it coordinate sub-agents or do the work itself?
   - Role: orchestrator / executor / hybrid?
   - Minimum inputs to avoid starvation? (file paths, error context, schema?)
   - Will it make external calls or receive user-controlled input?
   Classify using CONTEXT_RULES.md § Role Taxonomy. Derive budgets from the role table.

2. **Delegate draft + evals to skill-creator**: Invoke the `skill-creator` skill via the Skill tool.
   Pass the Context Contract answers as initial context so skill-creator skips its own role interview.
   Let skill-creator run its full loop: draft → test cases → evals → description optimization.

3. **Inject Context Contract** into the SKILL.md skill-creator produced.
   Place immediately after frontmatter. Include Result format, Result ceiling, Security fields.
   See CONTEXT_RULES.md § Context Contract Template.

4. **Audit gate**: `bash ~/.claude/skills/skill-builder/lint.sh <path>` — mechanical + security checks.
   PASS → done. FAIL → apply Fix Recipes, re-audit until clean.

---

## Audit Mode

1. Run mechanical linter: `bash ~/.claude/skills/skill-builder/lint.sh <path>`
2. Read the skill and run semantic deficiency checks (D1–D5 in CONTEXT_RULES.md).
3. Report combined findings:

```
Role: orchestrator
Mechanical lint: 2 failed / 5 passed
  BLOAT    [Critical ] F2 — Full diff literal in any prompt
            Fix: Pass branch name + file list; sub-agents fetch their own bounded slice
  MISSING  [Major    ] Required section: "## Context Contract"

Security audit: 2 patterns checked
  SECURITY [Critical ] S1 — Bash(*) grants unrestricted shell — scope to minimum operations
  SECURITY [Major    ] S2 — User-controlled input passed to sub-agent without trust boundary

Semantic audit: 5 patterns checked
  DEFICIENCY [D1] Executors dispatched with no file anchor — starvation risk
  DEFICIENCY [D3] "relevant files" used without explicit list — over-read risk
  DEFICIENCY [D6] Result format not declared — caller cannot bound received data

Verdict: FAIL
```

---

## Fix Mode

1. Run Audit; collect all violations (mechanical + semantic).
2. Apply fix recipes from CONTEXT_RULES.md § Fix Recipes.
3. Rewrite the skill; confirm with user before writing.
4. Re-run Audit on the new content; confirm zero violations.

---

## Learn Mode

When a new bloat or starvation pattern is discovered from an incident or audit:

1. Classify: is this **bloat** (agent received too much) or **deficiency** (agent received too little)?
2. Extract the anti-pattern as either:
   - A grep-able ERE expression (if mechanically detectable) → Bloat block with LINT_GREP
   - A trigger description (if semantic only) → Deficiency block with LINT_SEMANTIC: true
3. Assign: role scope, severity, one-line fix.
4. Show the proposed block to the user. Do NOT write yet.
5. On approval, append the block to CONTEXT_RULES.md under the correct section.
   `lint.sh` picks it up automatically on the next run — no script changes.
6. Run `bash lint.sh` on at least one known-clean skill to confirm no false positives.

---

## Lint Pass (internal — before writing any skill)

```bash
chmod +x ~/.claude/skills/skill-builder/lint.sh
bash ~/.claude/skills/skill-builder/lint.sh <path/to/skill>
```

If the skill file doesn't exist yet, check the draft content against the patterns
in CONTEXT_RULES.md § Bloat Patterns inline. Never emit a skill that would fail
its own mechanical lint.
