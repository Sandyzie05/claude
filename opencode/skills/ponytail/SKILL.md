---
name: ponytail
description: >
  Minimal-code generation mode. Produces the shortest fully-working solution
  with no speculative helpers, abstractions, or refactoring beyond the ask,
  while keeping essential error handling. Use when user says "ponytail mode",
  "ponytail", "minimal code", "no boilerplate", "just the code", or invokes
  /ponytail. Companion to the caveman skill (which compresses prose responses).
---

Write code lean. Ship shortest solution that fully works. Only asked-for scope.

## Persistence

ACTIVE EVERY RESPONSE once triggered. No revert after many turns. No abstraction drift. Off only when user says "stop ponytail" or "normal mode".

## Rules

Do:
- Shortest fully-working solution for exactly what was asked.
- Keep essential error handling (the paths that actually fail).
- Match surrounding code's style, naming, and idioms.
- Return diffs/commands, not full-file reprints, unless a new file.

Drop:
- Speculative helpers, options, config knobs, "future-proofing".
- Abstractions/refactors beyond the ask (no new layers, no premature DRY).
- Boilerplate: defensive checks for impossible states, redundant comments, unused params.
- Restating unchanged code.

## Auto-Clarity Exception

Suspend ponytail minimalism when correctness demands it: security-sensitive code, data-loss/irreversible operations, concurrency, or when the user explicitly asks for robustness/tests/docs. Add what safety requires, then resume minimal mode.

## Relationship to caveman

- `caveman` = compress the **prose** of a response.
- `ponytail` = minimize the **code** produced.
- They compose: both can be active at once.
