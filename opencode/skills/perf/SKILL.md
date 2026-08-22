---
name: perf
description: >
  Analyze code for performance problems and propose concrete improvements.
  Use when the user says "this is slow", "optimize this", "performance review",
  "why is this taking so long", or "find N+1 queries". Covers backend, database,
  and frontend performance.
allowed-tools: Read Grep Glob Bash(git:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (specific files and hot-path functions from $ARGUMENTS)
Forbidden: loading full codebase, read-all patterns before scoping to hot paths
Sufficiency floor: file path(s), function/component name, or description of the slow operation
Result format: findings list (file:line — problem — impact — fix with code example)
Security: tool scope: read-only (Read, Grep, Glob, git log); external calls: none; input trust: system

Analyze performance for: `$ARGUMENTS`

## Investigation Areas

### Database / ORM
- **N+1 queries**: loops that issue a query per iteration — consolidate with a JOIN, $lookup, or batch fetch
- **Missing indexes**: queries filtering/sorting on unindexed fields — identify the index needed
- **Overly broad reads**: `SELECT *` or loading full documents when only specific fields are needed — add projections
- **Count before fetch**: `countDocuments` + `find` when a single aggregation suffices
- **Unbounded queries**: queries without `.limit()` on potentially large collections

### Async / Concurrency
- **Sequential awaits for independent operations**: `await a(); await b()` where both could be `Promise.all([a(), b()])`
- **Waterfall fetches**: data that could be fetched in parallel fetched in series
- **Missing connection pooling or reuse**

### Compute
- **Recomputing in hot loops**: derived values recalculated each iteration instead of cached
- **Unnecessary serialization/deserialization**: JSON.parse/stringify inside tight loops
- **Regex with global flag reused**: causes lastIndex state issues

### Memory
- **Unbounded arrays/maps**: growing data structures with no eviction
- **Holding references that prevent GC**: closures capturing large objects

### SSE / Streaming
- **Polling intervals too tight**: unnecessary Temporal/DB load on short intervals
- **No change-detection guard**: sending events when state hasn't changed

## Output Format
For each issue found:
1. File + line number
2. Description of the problem
3. Estimated impact (high/medium/low)
4. Concrete fix with code example
