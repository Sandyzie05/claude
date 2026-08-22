---
name: migrate
description: >
  Help plan or implement a code or data migration — upgrading a dependency,
  migrating a database schema, refactoring a module's interface, or moving
  between frameworks/patterns. Use when the user says "migrate this", "upgrade
  from X to Y", "help me move to the new API", or "write a migration script".
allowed-tools: Read Grep Glob Bash(git:*) Bash(npm:*)
---

## Context Contract
Role: hybrid
Fetch strategy: targeted-reads (specific files being migrated, bounded to migration scope)
Forbidden: full codebase read; migrating outside declared scope without confirmation
Sufficiency floor: migration type (code/db/pattern), target API/schema version or destination pattern
Result format: migration plan + scope estimate + code changes + rollback procedure + risk list
Security: external calls: none; input trust: system

Migration task: `$ARGUMENTS`

## Process

### 1. Assess scope
- Find all callsites: `grep -r "old_pattern" --include="*.ts"` 
- Identify breaking changes in the new API/schema
- Estimate blast radius

### 2. Plan
- Determine if migration can be done incrementally (backward-compatible intermediary) or requires a flag-day cutover
- Identify rollback strategy: can the old version be restored quickly?
- List any data migrations that must run in a specific order

### 3. For code migrations (dependency upgrades, API changes)
- Read the migration guide / changelog for the new version
- Update one representative callsite manually, verify it works
- Apply the pattern across remaining callsites
- Run the full test suite
- Update any type definitions that changed

### 4. For database/schema migrations
- Write the migration as a reversible script (UP + DOWN)
- Never destructive in UP (drop column → rename first, drop in a later migration)
- Test on a copy of production data before running
- Document which rows/collections are affected and estimated row count

### 5. For pattern migrations (e.g., moving from direct DB to API client)
- Migrate one route end-to-end to validate the new pattern
- Ensure the new layer has equivalent auth/ownership checks
- Don't mix old and new patterns in the same file

## Output
Provide: migration plan, estimated scope, specific code changes, rollback procedure, and any data consistency risks.
