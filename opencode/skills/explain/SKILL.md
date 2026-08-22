---
name: explain
description: >
  Explain code deeply — what it does, why it's written that way, and any
  non-obvious design decisions. Use when the user says "explain this", "walk me
  through", "what does this do", or "help me understand". Adapts depth to the
  user's apparent expertise level.
allowed-tools: Read Grep Glob Bash(git:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (specific files + relevant functions; read breadth-first from $ARGUMENTS path)
Forbidden: loading full repository, reading unrelated files for context
Sufficiency floor: file path or code snippet; user expertise level inferred from conversation context
Result format: structured explanation — one-line summary, context, step-by-step walkthrough, non-obvious details, gotchas
Security: tool scope: read-only (Read, Grep, Glob, git log); external calls: none; input trust: system

Explain the code or concept: `$ARGUMENTS`

## Explanation Structure

1. **One-line summary** — what this code accomplishes in plain language.
2. **Context** — where it fits in the overall system (which layer, who calls it, what it depends on).
3. **Step-by-step walkthrough** — trace the execution flow. For each significant block, explain:
   - What it does
   - Why it does it that way (constraints, history, tradeoffs)
   - What would happen if it were different
4. **Non-obvious details** — race conditions, subtle invariants, security constraints, backwards-compatibility hacks, anything that isn't self-evident from the names.
5. **Data flow diagram** (ASCII) if the code involves multiple components passing data.
6. **Gotchas** — common mistakes when modifying this code, things that are easy to break.

## Style
- Use analogies to familiar concepts where helpful.
- Prefer concrete examples over abstract descriptions.
- Don't re-describe what readable variable names already say.
- If the code is doing something wrong or has known issues, say so clearly.
