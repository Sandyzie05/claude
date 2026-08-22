---
name: incident
description: >
  Analyze a production incident — diagnose root cause from logs/errors, propose
  an immediate fix, and write a postmortem. Use when the user says "production
  is down", "investigate this error", "write a postmortem", "users are seeing X
  error", or pastes a stack trace or error log.
allowed-tools: Read Grep Glob Bash(git:*) Agent
---

## Context Contract
Role: orchestrator
Fetch strategy: summaries-only (error description only — three sub-agents read logs, git history, blast radius)
Forbidden: full log content in orchestrator context; raw sub-agent output returned verbatim
Sufficiency floor: stack trace, error log excerpt, or error description
Result format: ranked root cause hypotheses + blast radius map + mitigation steps + postmortem document
Security: external calls: sub-agents read production logs and git (explicit-consent); input trust: user (logs may contain PII/secrets — redact credential values in output)

Analyze incident: `$ARGUMENTS`

## Orchestrator Pattern

Phase 2 investigation branches are independent — dispatch them as parallel sub-agents so all run simultaneously. The orchestrator (you) handles Phase 1 classification, synthesizes Phase 2 findings, and owns Phase 3+4.

---

## Phase 1: Immediate Classification (you — orchestrator)

Before dispatching sub-agents, classify the error yourself from the stack trace/log provided:

| Error type | Signals |
|---|---|
| `TypeError` / `Cannot read property` | null/undefined dereference |
| `MongoServerError` / query timeout | database issue |
| `ECONNREFUSED` / `ETIMEDOUT` | network/service connectivity |
| `gRPC NOT_FOUND` / `CANCELLED` | Temporal workflow issue |
| `JWT expired` / `401` | auth token issue |
| `OOMKilled` / `Exit 137` | memory exhaustion |

Identify:
1. **Error class** (from table above)
2. **First failure** — the earliest timestamp error, not the cascade
3. **Blast radius** — partial or total? Which users/features?

With this classification in hand, dispatch Phase 2 sub-agents.

---

## Phase 2: Parallel Investigation — dispatch three sub-agents simultaneously

Spawn all three in a single message. Give each the error class, first-failure line, and blast radius from Phase 1.

**Sub-agent A — Log & Telemetry Analyst:**
```
Production incident investigation — Log analysis.

Error class: [ERROR_CLASS]
First failure: [FIRST_FAILURE_LINE]
Blast radius: [BLAST_RADIUS]

Your job: find the root cause in logs and telemetry.
1. Search for the error pattern in source files and log infrastructure
2. Trace the call stack — read each file in the trace to find where the invariant breaks
3. Look for upstream cascades vs root cause — scroll ABOVE the main error for the trigger
4. Note any warnings or anomalies in the 5 minutes before the first failure

Report: root cause hypothesis (ranked 1-3 by evidence strength), with exact file:line citations.
```

**Sub-agent B — Recent Changes Finder:**
```
Production incident investigation — Recent changes analysis.

Error class: [ERROR_CLASS]
First failure time: [TIMESTAMP]
Blast radius: [BLAST_RADIUS]

Your job: find what changed recently that could have triggered this.
1. Run: git log --since="48 hours ago" --oneline
2. For each commit in the last 48h: read the diff for files mentioned in the stack trace
3. Check for: dependency bumps, config changes, schema migrations, logic changes near the error site
4. Check for deploys: any deployment annotations, version tags, or infrastructure changes

Report: top 3 recent changes most likely to have triggered the incident, with commit SHA + brief rationale.
```

**Sub-agent C — Blast Radius & Impact Mapper:**
```
Production incident investigation — Impact mapping.

Error class: [ERROR_CLASS]
First failure: [FIRST_FAILURE_LINE]

Your job: map the full blast radius.
1. Read the failing component's callers — what other features/services depend on it?
2. Check for: feature flags that could isolate it, circuit breakers, fallbacks that may have kicked in
3. Estimate: percentage of requests affected, user segments impacted, data integrity risk
4. Identify: any downstream side effects (incomplete writes, orphaned jobs, stale cache)

Report: complete blast radius map with severity (partial/total), affected user segments, and data integrity risks.
```

---

## Phase 3: Synthesize & Propose Mitigation (you — orchestrator)

Collect all three sub-agent reports. Cross-reference their findings:
- Does the log analyst's root cause align with the recent change the change finder identified?
- Does the blast radius match the error type?

Produce **top 1-3 hypotheses ranked by evidence**, explicitly marking unknowns.

Then propose the **fastest safe mitigation**:
- Revert if the cause is a recent deploy
- Feature flag off if the affected feature can be disabled
- Scale up if the cause is resource exhaustion
- Patch the specific bug if it's isolated

Mark all mutating actions as **approval-gated** — do not execute without explicit user confirmation.

---

## Phase 4: Postmortem

After mitigation is confirmed, write the postmortem using findings from all sub-agents:

```
## Incident: [Title]
**Date**: [date] | **Duration**: [X hours] | **Severity**: P[1-3]

### What happened
[1-2 sentences plain language summary]

### Timeline
- HH:MM — [event]
- HH:MM — [event]

### Root Cause
[Technical explanation — cite the log analyst + change finder evidence]

### Contributing Factors
- [Factor 1]

### Resolution
[What fixed it]

### Action Items
| Item | Owner | Due |
|------|-------|-----|
| Add monitoring for X | | |
| Fix underlying bug | | |
| Add test for this case | | |
```
