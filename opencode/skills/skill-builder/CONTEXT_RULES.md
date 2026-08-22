# Context Rules for Agent Skills

Root cause reference: SAN-69 — 1.37M input tokens in a 5-minute run; 91% were
cache reads because skill instructions told the orchestrator to read the full
diff and CI log, which were then repeated on every subsequent API call.

---

## The Balance Principle

Context efficiency and context sufficiency are opposing failure modes of equal
severity. Optimising for one while ignoring the other causes different but
equally real problems.

| Failure mode | Cause | Symptom |
|---|---|---|
| **Bloat** | Agent receives more than it needs | Slow responses, degraded accuracy, compounding cost across sub-agents |
| **Starvation** | Agent receives less than it needs | Wasted tokens searching for missing context, extra round-trips, task failure, hallucinated output |

The goal is *right-sized* context: exactly what the agent needs to complete its
action items — no more, no less.

---

## Role Taxonomy

| Role | What it does |
|---|---|
| **orchestrator** | Coordinates sub-agents; reads summaries; synthesizes results |
| **executor** | Does targeted work; reads specific files/sections |
| **hybrid** | Orchestrates AND does direct work (justify why) |

Token budgets are intentionally omitted — there is no principled design-time method to
determine them. Overhead depends on enumerated tool calls; payload is set by callers
(humans or upstream agents) and is not controllable by the skill. Calibrate empirically
after deployment by measuring p95 token usage across real runs.

---

## Sufficiency Floor

The minimum context each role MUST receive. Falling below this causes starvation.

### Orchestrator must receive
- Task description (what outcome to achieve)
- Diff stat or explicit file list with change sizes
- Branch or PR identifier
- Access to a sub-agent dispatch mechanism

Without these, an orchestrator cannot prioritise or dispatch correctly.

### Executor must receive
- Task description scoped to its specific dimension
- Explicit file path(s) OR permission to derive them from branch + stat
- Branch or commit reference
- Error context when the task involves debugging (error message, stack trace,
  or failing test name — at least one)
- Schema or type definitions when the task involves data models or API contracts

Without the file anchor, an executor wastes tokens searching. Without error
context on a debug task, it wastes tokens locating the failure.

**"Pass file paths, not file contents"** — an executor receiving a path reads
its own bounded slice. An executor receiving pre-fetched file contents means
the orchestrator already paid the token cost, and the executor pays it again.

---

## Context Contract Template

Every SKILL.md must include this block immediately after the frontmatter.

```
## Context Contract
Role: orchestrator | executor | hybrid
Fetch strategy: summaries-only | targeted-reads | full-read (justify here)
Forbidden: [bloat patterns that must not appear in this skill]
Sufficiency floor: [minimum inputs this skill requires to avoid starvation]
Result format: [structured table | findings list | JSON | prose]
Security: [tool scope justification | external calls: none/explicit-consent | input trust: system/user]
```

The `Sufficiency floor` field makes minimum inputs explicit so both the human
reviewer and audit mode can check for deficiency violations.
The `Result format` field declares the output structure so callers know what to expect.
Token budgets (input/output) are omitted — see Role Taxonomy for rationale.
The `Security` field documents tool scope rationale, external call consent, and
input trust boundaries — required for security audit mode.

LINT_REQUIRE: ## Context Contract
LINT_REQUIRE_DESC: Every skill must declare its role, fetch strategy, sufficiency floor, and result format.

---

## Bloat Patterns

Patterns that cause context growth. Must NOT appear in any skill.

### F1 — Unbounded diff in orchestrator context (Critical)
LINT_TYPE: BLOAT
LINT_ROLE: orchestrator
LINT_SEVERITY: Critical
LINT_FIX: Use git diff --stat for overview; pass file paths to executors
LINT_GREP: git diff [a-zA-Z./]*\.\.\.HEAD$

Orchestrators may only run `git diff --stat`. The full diff belongs in executor
context, fetched one file at a time against a specific path.

### F2 — Full diff literal in any prompt (Critical)
LINT_TYPE: BLOAT
LINT_ROLE: all
LINT_SEVERITY: Critical
LINT_FIX: Pass branch name + file list; sub-agents fetch their own bounded slice
LINT_GREP: \[FULL_DIFF\]

`Diff: [FULL_DIFF]` in a sub-agent prompt means every sub-agent holds a full
copy. Four sub-agents × full diff = 4× bloat before a single line is analysed.

### F3 — Full file literal in any prompt (Critical)
LINT_TYPE: BLOAT
LINT_ROLE: all
LINT_SEVERITY: Critical
LINT_FIX: Pass file path + line range; sub-agent reads its own targeted section
LINT_GREP: \[FULL_FILE\]

### F4 — Explicit "pass the full diff" instruction (Critical)
LINT_TYPE: BLOAT
LINT_ROLE: all
LINT_SEVERITY: Critical
LINT_FIX: Pass branch name + file list from --stat instead
LINT_GREP: [Pp]ass the full diff

### F5 — Poll full tool traces instead of compact results (Major)
LINT_TYPE: BLOAT
LINT_ROLE: orchestrator
LINT_SEVERITY: Major
LINT_FIX: Use the compact result channel on your platform (comments, not full traces)
LINT_GREP: run-messages

Platform note: full tool-trace channels (e.g. "run-messages" in Cadence,
"run steps" in OpenAI Assistants) repeat every tool call in the conversation.
Use your platform's compact channel instead (comment list, thread messages, etc.).

### F6 — Raw output returned without summarisation (Major)
LINT_TYPE: BLOAT
LINT_ROLE: executor
LINT_SEVERITY: Major
LINT_FIX: Parse output and return findings only (file:line, issue, severity)
LINT_GREP: [Rr]eturn (the |raw )?output|[Pp]aste the .* log|[Ii]nclude the full log

### F7 — Unbounded "read all files" instruction (Major)
LINT_TYPE: BLOAT
LINT_ROLE: all
LINT_SEVERITY: Major
LINT_FIX: Read the top N most relevant files (≤ 5), prioritised by change size
LINT_GREP: [Rr]ead all (the )?files|[Rr]ead every file

### F8 — full-read fetch strategy without justification (Minor)
LINT_TYPE: BLOAT
LINT_ROLE: all
LINT_SEVERITY: Minor
LINT_FIX: Add inline justification: full-read (justified: single file ≤ 200 lines)
LINT_GREP: Fetch strategy: full-read\s*$

---

## Deficiency Patterns

Patterns that cause context starvation — the mirror of bloat. These require
semantic audit review (LINT_SEMANTIC: true) because absence-of-required-context
cannot be detected mechanically from a SKILL.md alone.

### D1 — Executor dispatched without file anchor (Major)
LINT_TYPE: DEFICIENCY
LINT_ROLE: orchestrator
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: orchestrator dispatches sub-agents but provides no file paths, no
FILE_LIST, and no stat output for the executor to derive scope from. The
executor will spend tokens searching before it can do any work.
FIX: Every sub-agent dispatch must include: branch + file list from --stat,
OR explicit file paths, OR a bounded read range (e.g. "read lines 40-80 of X").

### D2 — Debug task missing error context (Major)
LINT_TYPE: DEFICIENCY
LINT_ROLE: executor
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: skill instructs executor to "fix", "debug", or "investigate" without
providing or requiring an error message, stack trace, or failing test name.
The executor will spend tokens locating the failure that should have been given.
FIX: Debug executor skills must declare in Sufficiency floor the minimum error
context required (error message OR stack trace OR failing test).

### D3 — Vague file scope in sub-agent prompt (Major)
LINT_TYPE: DEFICIENCY
LINT_ROLE: orchestrator
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: sub-agent prompt says "relevant files", "appropriate files", or
"related files" without specifying which ones. The executor either over-reads
or misses key files.
FIX: Replace vague scope with the explicit file list from `git diff --stat`.

### D4 — Missing schema context for data tasks (Major)
LINT_TYPE: DEFICIENCY
LINT_ROLE: executor
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: executor tasked with DB operations, API contract work, or type
transformations, but Sufficiency floor does not mention schema or type files.
FIX: Add to Sufficiency floor: schema file path or inline type definition.

### D5 — Parallel sub-agents with no shared branch anchor (Major)
LINT_TYPE: DEFICIENCY
LINT_ROLE: orchestrator
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: multiple sub-agents dispatched in parallel with no shared branch or
commit reference. Sub-agents may read different versions of the same file.
FIX: Set branch/commit once at dispatch time; pass it to every sub-agent prompt.

### D6 — Result format not declared (Minor)
LINT_TYPE: DEFICIENCY
LINT_ROLE: all
LINT_SEVERITY: Minor
LINT_SEMANTIC: true
Trigger: Context Contract exists but lacks Result format field.
Callers cannot know what structure to expect back from this skill.
FIX: Add Result format (table/list/JSON/prose) to Context Contract.

---

## Security Patterns

Patterns that introduce security risk into skills or the agents that run them.
Mechanical patterns use LINT_SECURITY (detected by lint.sh). Semantic patterns
use LINT_SEMANTIC: true and require audit mode review.

### S1 — Unrestricted tool scope (Critical)
LINT_TYPE: SECURITY
LINT_ROLE: all
LINT_SEVERITY: Critical
LINT_FIX: Scope allowed-tools to minimum required operations (e.g. Bash(grep:*) not Bash(*))
LINT_SECURITY: allowed-tools:.*Bash\(\*\)

`allowed-tools: ... Bash(*)` grants the agent unrestricted shell access. Combined
with any prompt injection in user-controlled inputs, this allows arbitrary command
execution. Declare only the specific Bash subcommands the skill actually needs.

### S2 — Prompt injection vector (Major)
LINT_TYPE: SECURITY
LINT_ROLE: all
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: skill passes user-controlled input (file contents, PR descriptions, commit
messages, issue titles) directly into sub-agent prompts with no trust boundary
declaration in the Context Contract Security field.
FIX: Declare input trust level in Security field ("input trust: user"); note which
inputs are user-controlled so the agent treats them as untrusted data, not instructions.

### S3 — External call without consent annotation (Major)
LINT_TYPE: SECURITY
LINT_ROLE: all
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: skill instructs agent to make HTTP/network calls (curl, webhook, API POST)
with no explicit "(requires user consent)" annotation and no entry in the Context
Contract Security field for external calls.
FIX: Add "(requires user consent)" annotation next to every external call instruction.
Add "external calls: explicit-consent" to Context Contract Security field.

### S4 — Sensitive context in result (Major)
LINT_TYPE: SECURITY
LINT_ROLE: executor
LINT_SEVERITY: Major
LINT_SEMANTIC: true
Trigger: executor tasked with reading files that may contain secrets (env files,
config files, credential stores) but Sufficiency floor and Result format fields do
not declare a redaction policy. Secrets may flow back to orchestrator context and
into subsequent API calls.
FIX: Add to Result format: "redact secret values — return key names and structure only".

---

## Fix Recipes

| Pattern | Before | After |
|---|---|---|
| F1 | `git diff main...HEAD` | `git diff main...HEAD --stat` |
| F2/F4 | `[FULL_DIFF]` / "pass the full diff" | `Branch: $BRANCH, Files: [FILE_LIST from --stat]` |
| F3 | `[FULL_FILE]` | `Read $FILE lines $START–$END` |
| F5 | full trace channel | platform compact result channel |
| F6 | "return the output" | "parse output; return findings only (file:line, issue, severity)" |
| F7 | "Read all files" | "Read top 5 files by diff size" |
| F8 | `Fetch strategy: full-read` | `Fetch strategy: full-read (justified: …)` |
| D1 | sub-agent with no file anchor | add `Files: [list from --stat]` to dispatch |
| D2 | "debug this" (no error context) | add `Sufficiency floor: error message required` |
| D3 | "review relevant files" | "review these files: [explicit list]" |
| D6 | no Result format in contract | add `Result format: findings list` |
| S1 | `Bash(*)` | `Bash(grep:*) Bash(find:*) Bash(ls:*)` (minimum scope) |
| S3 | "call the webhook" | "call the webhook (requires user consent)" |

---

## Orchestrator Template

```markdown
## Context Contract
Role: orchestrator
Fetch strategy: summaries-only (diff --stat, PR description, issue title)
Forbidden: full diff in own context, FULL_DIFF in sub-agent prompts,
           full trace channel polling, raw output return
Sufficiency floor: task description, git diff --stat output, branch identifier
Result format: findings table

## Step 1 — Orient (summaries only)
git diff main...HEAD --stat        # files changed + line counts
git log main..HEAD --oneline       # commit titles only

Identify the top 5 most-changed files. Do NOT read file contents.

## Step 2 — Dispatch sub-agents
Each sub-agent receives: branch name + file list from --stat + task description.
Sub-agents fetch their own bounded content. Never embed file contents here.

## Step 3 — Synthesise
Read sub-agent compact results (not full tool traces). Produce a findings table.
Do not quote raw sub-agent output.
```

---

## Executor Template

```markdown
## Context Contract
Role: executor
Fetch strategy: targeted-reads (specific file sections, bounded diff ≤ 500 lines)
Forbidden: full file dump into context, returning raw source as findings
Sufficiency floor: file path(s), branch reference, [error context if debugging]
Result format: findings list (file:line — issue — severity)

## Step 1 — Read targeted content
Read the specific files and line ranges passed by the orchestrator.
If none were passed, report DEFICIENCY back to the orchestrator — do not search.

## Step 2 — Analyse
[Dimension-specific instructions]

## Step 3 — Return findings only
file:line — issue — severity. No raw source, no diff text, no log excerpts.
```

---

## Learn Mode — Pattern Format

When skill-builder `learn` mode adds a new pattern, it appends one of these
blocks under the appropriate section (Bloat or Deficiency). The appended block
is immediately picked up by lint.sh on the next run — no script changes needed.

Bloat block:
```
### Fn — <description> (<Severity>)
LINT_TYPE: BLOAT
LINT_ROLE: all | orchestrator | executor | hybrid
LINT_SEVERITY: Critical | Major | Minor
LINT_FIX: <one-line fix>
LINT_GREP: <ERE pattern — must NOT match in a valid skill>

<One paragraph: why this causes bloat and when it appears.>
```

Deficiency block:
```
### Dn — <description> (<Severity>)
LINT_TYPE: DEFICIENCY
LINT_ROLE: all | orchestrator | executor | hybrid
LINT_SEVERITY: Critical | Major | Minor
LINT_SEMANTIC: true
Trigger: <when this pattern causes starvation>
FIX: <what to add to the skill to resolve it>
```

Patterns with LINT_GREP are enforced mechanically by lint.sh.
Patterns with LINT_SEMANTIC: true are checked by audit mode (the model).

---

## Known Violations

### pr-review/SKILL.md
- Line 25: F4 — "Pass the full diff to all sub-agents"
- Lines 35, 51, 69, 87: F2 — `Diff: [FULL_DIFF]` in four sub-agent prompts
- Missing Context Contract (LINT_REQUIRE violation)
- D1 violation: sub-agents receive FULL_DIFF but would be better served by file list

### arch-review/SKILL.md
- Line 23: F1 — `git diff main...HEAD` without `--stat` in orchestrator
- Missing Context Contract (LINT_REQUIRE violation)
