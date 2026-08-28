---
description: Force a Plan -> Approval -> Execute pattern for any multi-file change.
argument-hint: "<what you want to accomplish>"
---

Goal: $ARGUMENTS

Phase 1 — PLAN (read-only). Do not modify any files. Produce:
1. Intent — one sentence.
2. Files to change — ordered list, one line each.
3. Risk / blast radius — what else could break.
4. Rollback — one-line revert strategy.
5. Test plan — exact commands + expected output.
6. Open questions — what needs my input first.

Then STOP. Wait for "approved" or "change X".

Phase 2 — EXECUTE (only after approval).
- Edit one file at a time; summarize each diff in 3 lines.
- Run the test plan at the end. If it fails, stop and propose a fix — do not retry blindly.

Constraints: no push/deploy/destructive commands without explicit per-action approval. If > 5 files, break into sub-plans.
