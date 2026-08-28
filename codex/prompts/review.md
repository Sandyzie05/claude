---
description: Review the current diff for correctness, security, and simplicity.
argument-hint: "<optional: base branch or focus area>"
---

Review the pending changes. Base/focus (optional): $ARGUMENTS

1. Get the diff: `git diff` (or `git diff <base>...HEAD` if a base was given).
2. Rank findings most-severe first. For each: file:line, one-sentence defect, and a concrete failure scenario (inputs -> wrong output/crash). Skip style nits unless they cause bugs.
3. Prioritize: correctness bugs, security/data-loss, then simplification and missing test coverage.
4. End with a one-line verdict: safe to ship / fix-before-merge (with the blocking items).

Read-only — do not edit unless I ask you to apply a fix.
