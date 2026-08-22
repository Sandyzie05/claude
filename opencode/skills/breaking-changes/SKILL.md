---
name: breaking-changes
description: >
  Identify breaking changes in a diff, PR, or dependency upgrade. Use when the
  user says "are there breaking changes", "will this break anything", "check for
  breaking changes", or "what changed in this library version". Covers API
  contracts, database schemas, and inter-service interfaces.
allowed-tools: Bash(git:*) Read Grep Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (git diff --stat then specific changed files)
Forbidden: reading entire codebases, loading full diff without filtering to public interfaces
Sufficiency floor: branch reference or tag pair (old..new) or diff text
Result format: findings list (what changed, affected consumers, migration action required)
Security: tool scope: git read-only (diff, log), file reads; external calls: none; input trust: system

Find breaking changes in: `$ARGUMENTS`

A breaking change is any modification that requires consumers to update their code or data to avoid errors.

## Categories to Check

### API / Interface Changes
- Removed or renamed endpoints, methods, or functions
- Added required parameters (callers must now supply them)
- Changed parameter types (stricter types break existing valid inputs)
- Changed response shape (removed fields, renamed fields, changed types)
- Changed HTTP status codes for existing conditions
- Changed error response format

### Database Schema Changes
- Removed columns/fields
- Renamed columns/fields (without a compatibility alias)
- Changed column type (e.g., string → int)
- Added NOT NULL constraints without defaults (breaks existing rows)
- Changed unique constraint (may reject data that was previously valid)

### Behavioral Changes
- Changed auth requirements (endpoint now requires auth that didn't before)
- Changed ownership rules (different users can/can't access)
- Changed pagination defaults (consumers relying on old page size)
- Changed sort order
- Changed error handling (errors that were silent now throw)

### Dependency / Contract Changes
- Changed environment variable names or formats
- Changed config file structure
- Changed event/message payload schema
- Changed CLI argument names or flags

## Process
1. Get the diff: `git diff main...HEAD` or `git diff <old-tag>..<new-tag>`
2. For each changed public interface, check if existing consumers would still work unchanged
3. Flag as breaking, deprecation, or non-breaking addition

## Output
For each breaking change: what changed, who is affected, and what callers must do to adapt.
