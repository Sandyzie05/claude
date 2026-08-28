---
description: Read-only investigation, summarized — keep main context lean.
argument-hint: "<what to investigate, in plain English>"
---

Investigate the following in this repo, read-only. Do NOT edit, write, push, or run mutating commands.

Task: $ARGUMENTS

Return <=400 words in this format:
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
No raw file dumps or tool transcripts — summarize. If Codex supports a read-only/plan agent on your version, run this there to isolate context.
