---
name: db-schema
description: >
  Design or review a database schema — MongoDB collections, PostgreSQL tables,
  indexes, relationships, and migration strategy. Use when the user says "design
  this schema", "review my schema", "what indexes do I need", "model this data",
  or "is this schema good".
allowed-tools: Read Grep Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (existing schema files if available, bounded)
Forbidden: full codebase read for schema discovery
Sufficiency floor: database task description or existing schema to review
Result format: schema definition + index list + sample queries + migration notes
Security: external calls: none; input trust: system

Database schema task: `$ARGUMENTS`

## Schema Design Principles

### Model for your query patterns
- Identify the top 5 queries this schema must serve efficiently
- Design the schema so those queries don't require multi-collection JOINs or full scans
- Denormalize deliberately when it avoids expensive joins on hot paths

### Normalization vs Denormalization
- Normalize (separate collections/tables) when: data is updated independently, size is large, multiple owners
- Denormalize (embed/duplicate) when: data is read together always, data changes rarely, 1:1 or 1:few relationship

### MongoDB-specific
- Embed when the child object has no independent lifecycle (address in user doc)
- Reference when the child is shared, large, or needs independent queries
- Array fields should be bounded (never append-only unbounded arrays in a document)
- Avoid deeply nested documents — each level of nesting makes queries harder
- Use `ObjectId` for all `_id` fields; store relationships as `ObjectId` with a consistent naming convention (`userId`, `projectId`)

### PostgreSQL-specific
- Every table needs `created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`, `updated_at TIMESTAMPTZ`
- Foreign keys: always explicit with ON DELETE behavior
- JSONB columns: use for truly schemaless data; don't use to avoid defining a proper schema

### Indexes
Must-have indexes:
- Every field in `WHERE` clauses on high-traffic queries
- Every foreign key field
- Fields used in `ORDER BY` on paginated queries
- Compound index order: equality fields first, range fields last, sort fields last

### Schema Evolution
- Adding a nullable column/field: safe
- Adding a NOT NULL column without default: breaking — add with default, then backfill, then drop default
- Removing a column: always requires a two-phase deploy (stop writing → wait for rollout → remove)
- Renaming: use a compatibility alias, write to both, migrate readers, then remove old

## Output
Provide the schema definition, index list, sample queries it serves, and any migration notes.
