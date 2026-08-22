---
description: Force a Plan → Approval → Execute pattern for any multi-file change.
argument-hint: "<what you want to accomplish>"
---

Goal: $ARGUMENTS

**Phase 1 — PLAN (read-only).** Do not modify any files.
Produce a plan with these sections:
1. **Intent** — one sentence.
2. **Files to change** — ordered list with a one-line description per file.
3. **Risk / blast radius** — what else could break (other modules, running processes, deployed environments).
4. **Rollback** — one-line revert strategy.
5. **Test plan** — exactly how we'll know it worked (commands, expected output).
6. **Open questions** — what needs my input before we start.

**Then STOP.** Wait for me to say "approved" or "change X".

**Phase 2 — EXECUTE (only after I approve).**
- Edit one file at a time.
- After each file, stop and summarize the diff in 3 lines.
- Run the test plan at the end.
- If anything in the test plan fails, stop and propose a fix. Do not retry blindly.

**Constraints**
- No `git push`, no deploys, no destructive infra commands without explicit approval each time.
- If the plan touches > 5 files, break into sub-plans.
