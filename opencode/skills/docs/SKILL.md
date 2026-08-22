---
name: docs
description: >
  Generate or update documentation for code — JSDoc/TSDoc comments, README
  sections, API docs, or architecture notes. Use when the user says "document
  this", "add docs", "write a README", "generate jsdoc", or "document the API".
allowed-tools: Read Grep Glob Write Edit
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (specific files/functions to document — bounded)
Forbidden: full codebase read for documentation discovery
Sufficiency floor: code target (function, module, API endpoint) to document
Result format: formatted documentation blocks (JSDoc/TSDoc comments, README sections, API schema)
Security: external calls: none; input trust: system

Generate documentation for: `$ARGUMENTS`

## Process

1. **Read the target** — understand what needs documenting.
2. **Check existing doc style** — find neighboring documented files and match the format exactly (JSDoc, TSDoc, docstrings, etc.).
3. **Generate documentation**:

### For Functions/Classes (inline docs)
- One-line summary (imperative mood for functions: "Returns...", "Creates...", "Validates...")
- `@param` for each parameter: type, name, and what it represents
- `@returns` describing what's returned (and when null/undefined is returned)
- `@throws` for errors that propagate to the caller
- `@example` for non-trivial usage
- Only document the *why* or *non-obvious constraints* — don't repeat what the signature already says

### For README / Module docs
- Purpose: what problem does this solve?
- Usage examples with realistic inputs/outputs
- Configuration options
- Constraints and known limitations
- Links to related modules

### For API endpoints
- Route, method, auth requirements
- Request schema (body, params, query)
- Response schema for success and each error case
- Side effects

## Rules
- Never add comments that just restate the code (`// increment counter` above `count++`).
- Don't document private methods unless they're complex enough to warrant it.
- Update existing docs when they're stale — don't leave contradictions.
