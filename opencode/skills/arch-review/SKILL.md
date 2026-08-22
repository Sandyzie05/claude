---
name: arch-review
description: >
  Review or design software architecture — layering, service boundaries,
  dependency direction, data flow, and scalability concerns. Use when the user
  says "review the architecture", "is this design good", "how should I structure
  this", or "architecture feedback".
allowed-tools: Read Grep Glob Bash(git:*) Agent
---

## Context Contract
Role: orchestrator
Fetch strategy: summaries-only (git diff --stat, file list — sub-agents read file contents)
Forbidden: full diff or full file contents in orchestrator context; FULL_DIFF in sub-agent prompts
Sufficiency floor: file paths or diff stat, branch identifier
Result format: findings table grouped by severity (critical/major/minor) with file:line references
Security: external calls: none; input trust: system

Architecture review: `$ARGUMENTS`

## Orchestrator Pattern

Six review dimensions are largely independent. Dispatch them as parallel sub-agents so all six run simultaneously, then synthesize into a unified report. Each sub-agent reads the relevant code and reports findings only for its dimension.

## Step 1 — Read the diff/files yourself first

Before dispatching sub-agents, run:
```bash
git diff main...HEAD --stat        # what files changed
git diff main...HEAD               # full diff (pass relevant sections to each sub-agent)
```

Identify the top 5-10 most relevant files. You will pass these paths to every sub-agent.

## Step 2 — Dispatch six parallel sub-agents

Spawn all six in a single message. Give each: the list of relevant files + their specific dimension.

**Sub-agent 1 — Layering & Separation of Concerns:**
```
Read these files: [FILE_LIST]
Review ONLY: do layers have clear single responsibilities? Do routes contain business logic (they shouldn't)? Do services reach into the HTTP layer? Is data access mixed with business logic?
Report: strengths, concerns (severity: critical/major/minor), and specific recommendations with file:line references.
```

**Sub-agent 2 — Dependency Direction:**
```
Read these files: [FILE_LIST]
Review ONLY: do dependencies point inward (framework → business logic → domain)? Does business logic import from routes or HTTP utilities? Are shared types in a dedicated package with no circular deps?
Report: strengths, concerns (severity: critical/major/minor), and specific file:line references.
```

**Sub-agent 3 — Abstraction Quality:**
```
Read these files: [FILE_LIST]
Review ONLY: is each abstraction earning its complexity (used 3+ times, or genuinely cleaner)? Leaky abstractions? Are external dependencies (DB, HTTP, queues) isolated behind interfaces?
Report: strengths, concerns (severity: critical/major/minor), and specific file:line references.
```

**Sub-agent 4 — Data Flow:**
```
Read these files: [FILE_LIST]
Review ONLY: is data ownership clear (who creates, who mutates, who reads)? Are there bidirectional data flows creating tight coupling? Are there God objects/services that know too much?
Report: strengths, concerns (severity: critical/major/minor), and specific file:line references.
```

**Sub-agent 5 — Scalability Concerns:**
```
Read these files: [FILE_LIST]
Review ONLY: are there stateful in-process caches that won't work across multiple instances? Synchronous operations in hot paths that could be async/queued? Single points of failure with no graceful degradation?
Report: strengths, concerns (severity: critical/major/minor), and specific file:line references.
```

**Sub-agent 6 — Security Architecture:**
```
Read these files: [FILE_LIST]
Review ONLY: are auth/authz decisions made at the right layer (not scattered)? Principle of least privilege? Is sensitive data isolated from logging and serialization paths?
Report: strengths, concerns (severity: critical/major/minor), and specific file:line references.
```

## Step 3 — Synthesize

Collect all six reports and produce:

### Strengths
(aggregated across all dimensions)

### Concerns

Group by severity:
- **Critical** — architectural flaw that will cause production issues or security breach
- **Major** — significant problem that will slow development or create bugs
- **Minor** — improvement opportunity without immediate risk

For each concern: dimension | file:line | issue | recommendation.

### Overall Verdict
- **Approve** — no critical concerns, majors are addressed in recommendations
- **Needs Changes** — one or more majors require resolution before shipping
- **Needs Discussion** — architectural decision required before proceeding
