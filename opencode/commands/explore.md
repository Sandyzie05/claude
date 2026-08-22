---
description: Delegate read-only investigation to a subagent to keep main context lean.
argument-hint: "<what to investigate, in plain English>"
---

Delegate this investigation to a read-only subagent, separate context.
(In opencode, use the `@subagent-name` mention or the built-in `plan`/read-only agent — see your
opencode agent config. This command assumes such an agent exists; adjust the reference if not.)

**Task for subagent:**
$ARGUMENTS

**Subagent brief:**
- Scope: the current repo only.
- Must read files, grep, and run read-only shell commands; must NOT edit, write, push, or run mutating commands.
- Return **≤400 words**: a structured summary with file:line citations + a short "open questions" list.
- Return format:
  ```
  Findings:
    - <bullet with file:line>
  Citations:
    - <path>:<line> — <1-line relevance>
  Open Questions:
    - <if any>
  Recommended Next Step:
    - <1 sentence>
  ```
- Do NOT include raw tool-call transcripts or raw file dumps. Summarize.

When the subagent returns, pass its summary back to me verbatim before taking any action.
