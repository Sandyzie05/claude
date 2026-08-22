---
name: pr-review
description: >
  Perform a thorough code review of a pull request or branch diff. Use when the
  user says "review this PR", "review my changes", "code review", or provides a
  branch name or diff to review. Covers correctness, security, performance,
  test coverage, and maintainability.
allowed-tools: Bash(git:*) Read Grep Glob Agent
---

## Context Contract
Role: orchestrator
Fetch strategy: summaries-only (git diff --stat, PR description — sub-agents fetch targeted file sections)
Forbidden: full diff or full file contents in orchestrator context; passing full diff content in any sub-agent prompt; raw sub-agent output returned verbatim
Sufficiency floor: branch name + git diff --stat output; PR description optional
Result format: findings table (file:line — dimension — issue — severity) + merge recommendation (Approve/Request Changes/Needs Discussion)
Security: external calls: sub-agents read code only; input trust: system; diff may contain secrets — never embed raw diff content in sub-agent prompts

Perform a comprehensive code review. If `$ARGUMENTS` is a branch name, diff against main. Otherwise review the current working diff.

## Orchestrator Pattern

Four review dimensions are independent — dispatch them as parallel sub-agents so all run simultaneously against the same diff. Each sub-agent is a specialist with a focused lens. The parent (you) synthesizes the final verdict.

## Step 1 — Gather the diff

```bash
git diff main...HEAD --stat        # files changed + line counts
git log main..HEAD --oneline       # commits in branch
```

Assess the file list and line counts from `--stat`. Pass the branch name and file list to sub-agents — they will read their own bounded file sections.

## Step 2 — Dispatch four parallel specialist sub-agents

Spawn all four in a single message.

**Sub-agent 1 — Security Auditor:**
```
You are reviewing this diff for SECURITY issues ONLY. Do not comment on style, performance, or correctness unless it's a security issue.

Branch: $BRANCH
Files: [list from git diff --stat]

Read only the specific file sections relevant to your security lens. Do not load full file contents unnecessarily.

Check for:
- Injection risks: SQL, command, XSS, template injection — user input reaching query/render paths
- Auth/authz: ownership checks missing, endpoints skipping authentication, privilege escalation
- Secrets: hardcoded credentials, API keys, tokens — even in tests
- Input validation gaps at system boundaries (user input, external API responses)
- SSRF: outbound HTTP to URLs derived from user input without allowlisting
- Sensitive data in logs or client-facing error messages

For each finding: file path, line numbers, issue, severity (Critical/High/Medium), concrete fix.
Report "No security findings" if clean.
```

**Sub-agent 2 — Correctness Reviewer:**
```
You are reviewing this diff for CORRECTNESS issues ONLY. Do not comment on security, style, or performance.

Branch: $BRANCH
Files: [list from git diff --stat]

Read only the specific file sections relevant to your correctness lens. Do not load full file contents unnecessarily.

Check for:
- Logic errors, off-by-one, wrong operator, inverted condition
- Null/undefined dereference, missing optional chaining
- Error paths: errors swallowed silently, wrong HTTP status codes, missing error propagation
- Race conditions, missing atomicity, stale state in async code
- Data consistency: missing transactions, partial updates that can leave inconsistent state

For each finding: file path, line numbers, issue, severity (Critical/Major/Minor), concrete fix.
Report "No correctness findings" if clean.
```

**Sub-agent 3 — Performance Reviewer:**
```
You are reviewing this diff for PERFORMANCE issues ONLY.

Branch: $BRANCH
Files: [list from git diff --stat]

Read only the specific file sections relevant to your performance lens. Do not load full file contents unnecessarily.

Check for:
- N+1 queries: loops issuing one query per iteration — suggest JOIN or batch fetch
- Missing database indexes implied by new query patterns
- Sequential awaits for independent async operations that could be Promise.all
- Unbounded data structures or missing pagination on large collections
- Unnecessary serialization/deserialization inside hot loops
- Overly broad reads (SELECT * when only specific fields needed)
- Polling intervals too tight, or no change-detection guard on SSE/streaming

For each finding: file path, line numbers, issue, estimated impact (High/Medium/Low), concrete fix.
Report "No performance findings" if clean.
```

**Sub-agent 4 — Test Coverage Reviewer:**
```
You are reviewing this diff for TEST COVERAGE quality ONLY.

Branch: $BRANCH
Files: [list from git diff --stat]

Read only the specific file sections relevant to your test coverage lens. Do not load full file contents unnecessarily.

Check for:
- New code paths with no corresponding tests
- Missing tests for error branches and edge cases (null input, empty array, boundary values)
- Tests that only assert happy path and ignore failure modes
- Mocks that hide real behavior (mock/prod divergence risk — real DB vs mocked DB)
- Tests that assert implementation details instead of behavior (internal method call counts)
- Tests that are redundant (same path tested with cosmetically different inputs)

For each finding: file path, what's untested, severity (Must Add/Should Add/Nice to Have).
Report "Coverage looks good" if no gaps found.
```

## Step 3 — Synthesize final verdict

Collect all four sub-agent reports and produce:

### Summary Table

| # | File | Lines | Dimension | Severity | Issue |
|---|------|-------|-----------|----------|-------|
| 1 | path/to/file.ts | 42-45 | Security | Critical | ... |
| 2 | ... | | | | |

### Findings by Severity

**Critical — must fix before merge** (security holes, data loss, crash)

**Major — should fix** (correctness bugs, missing tests for important paths)

**Minor — nice to fix** (small inefficiencies, style)

### Overall Recommendation

- **Approve** — no critical or major findings
- **Request Changes** — one or more critical/major findings listed above
- **Needs Discussion** — design question requiring clarification before proceeding
