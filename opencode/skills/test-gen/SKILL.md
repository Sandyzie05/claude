---
name: test-gen
description: >
  Generate comprehensive tests for a file, function, or module. Use when the
  user says "write tests", "generate tests", "add test coverage", or "test this
  function". Produces unit tests with edge cases, error paths, and mocks that
  match the project's existing test framework and style.
allowed-tools: Read Grep Glob Bash(npx:*) Bash(npm:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (target file + direct imports + existing test file for pattern matching)
Forbidden: full codebase read; generating tests without reading the source first
Sufficiency floor: target file/function/module path to test
Result format: test file with describe/it blocks (happy paths, boundaries, errors, side effects, security paths)
Security: external calls: npm/vitest (local); input trust: system

Generate tests for: `$ARGUMENTS`

## Process

1. **Discover the test framework** — look for vitest/jest/mocha config, existing test files near the target. Match their import style, describe/it structure, and assertion library exactly.
2. **Read the target** — understand inputs, outputs, side effects, dependencies.
3. **Read 1–2 neighboring test files** — copy patterns for mocking, setup/teardown, async handling.
4. **Identify test cases**:
   - Happy paths (typical inputs)
   - Boundary values (empty string, zero, max length, null/undefined)
   - Error paths (thrown errors, rejected promises, invalid input)
   - Side effects (DB writes, external calls — verify they're called with correct args)
   - Security-relevant paths (ownership checks, auth)

5. **Write tests** — one `describe` per function/class, one `it` per behavior, descriptive names ("returns null when user does not own chat").
6. **Run them**: `npx vitest run <test-file>` or equivalent. Fix failures.

## Rules
- Never mock what you can test directly.
- Keep mocks minimal — only mock external I/O (DB, HTTP, filesystem).
- Coverage target: all branches, especially error paths.
- Do NOT add tests that just assert implementation details (internal method calls) — test behavior.
