---
name: sql
description: >
  Write, review, or optimize SQL queries and database schemas. Use when the user
  says "write this SQL", "optimize this query", "explain the query plan", "design
  this schema", or "is this query efficient". Covers PostgreSQL, MySQL, SQLite,
  and MongoDB aggregations.
allowed-tools: Read Grep Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (schema files if available; bounded)
Forbidden: user input interpolated directly into generated queries; raw schema dumps
Sufficiency floor: SQL task description or query/schema to review; target DB dialect (PostgreSQL/MySQL/SQLite/MongoDB)
Result format: optimized queries or schema definitions + explanation of design decisions
Security: external calls: none; input trust: user (SQL task is user-provided — always parameterized queries, never string interpolation)

SQL task: `$ARGUMENTS`

## Query Writing
- Use explicit column lists instead of `SELECT *`
- Prefer CTEs (`WITH`) over deeply nested subqueries for readability
- Always alias derived tables and CTEs with meaningful names
- Use parameterized queries — never interpolate user input

## Query Review Checklist
- **Index usage**: Does the WHERE clause filter on indexed columns? Is there a range scan where an equality scan would work?
- **Join order**: Are smaller tables joined first? Are join conditions on indexed columns?
- **N+1**: Is this query inside a loop? Can it be batched with an `IN` clause or single JOIN?
- **DISTINCT / GROUP BY**: Is the DISTINCT necessary, or does it hide a join that produces duplicates?
- **LIKE '%value'**: Leading wildcard prevents index use — consider full-text search
- **Functions on indexed columns**: `WHERE LOWER(email) = ?` prevents index use — store pre-normalized
- **Implicit type coercion**: mismatched types in WHERE conditions cause full scans
- **OFFSET pagination**: slow on large tables — prefer keyset pagination (`WHERE id > last_seen_id`)

## Schema Design
- Primary keys: prefer surrogate keys (UUID or auto-increment) over composite natural keys
- Foreign keys: always define with appropriate `ON DELETE` behavior (CASCADE, SET NULL, RESTRICT)
- NOT NULL by default unless absence has distinct meaning from empty/zero
- Indexes: index foreign keys, columns in frequent WHERE/ORDER BY/JOIN conditions
- Avoid wide rows: split rarely-accessed large columns to a separate table
- Timestamps: always include `created_at`, `updated_at` with timezone

## MongoDB Aggregation Notes
- Use `$match` as early as possible to reduce documents in pipeline
- `$lookup` without a `pipeline` does a full collection scan on the joined collection — add a `$match` inside the `pipeline` and ensure an index exists
- Avoid `$unwind` on arrays that could be large — consider `$filter` instead
