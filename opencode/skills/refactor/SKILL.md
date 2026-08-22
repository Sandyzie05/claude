---
name: refactor
description: >
  Refactor code for clarity, maintainability, or to fix a structural problem.
  Use when the user says "refactor this", "clean up this code", "this is too
  complex", "extract this logic", or "simplify this function". Makes targeted
  changes without altering behavior.
allowed-tools: Read Grep Glob Edit Bash(npm:*) Bash(npx:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (target file + related test file — bounded)
Forbidden: full codebase read; changing behavior (tests must pass before and after)
Sufficiency floor: target file(s) and refactor goal (simplify/extract/reduce complexity)
Result format: refactored code (file edits) + explanation of changes and rationale
Security: external calls: npm run test:ci (local); input trust: system

Refactor: `$ARGUMENTS`

## Rules (non-negotiable)
- **Behavior must not change.** Run tests before and after. If tests break, the refactor is wrong.
- **One concern per PR.** Don't mix refactor with feature changes or bug fixes.
- **Don't add features.** No new functionality, no extra configurability, no "while we're here" improvements beyond the stated goal.

## Process

1. Read the target file(s) and understand the current behavior fully.
2. Identify the specific problem: complexity, duplication, leaky abstraction, parameter sprawl, etc.
3. Run existing tests to establish a baseline: `npm run test:ci` or equivalent.
4. Apply the refactor using the smallest possible change:
   - **Extract function**: pull repeated or complex logic into a named function
   - **Inline variable**: remove intermediate variables that add no clarity
   - **Rename**: use names that reflect intent, not implementation
   - **Consolidate duplication**: replace copy-paste blocks with a shared abstraction only if used 3+ times
   - **Reduce nesting**: early returns, guard clauses
   - **Separate concerns**: split functions that do two different things
5. Run tests again. Fix any failures caused by the refactor.
6. Briefly explain what changed and why.

## What NOT to do
- Don't change public interfaces unless explicitly asked.
- Don't add docstrings, comments, or type annotations to code you didn't change.
- Don't create abstractions for code used in only one place.
- Don't reformat code that wasn't part of the change.
