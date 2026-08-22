---
name: types
description: >
  Improve TypeScript types — fix `any`, add missing types, design better type
  hierarchies, or explain complex generic types. Use when the user says "fix the
  types", "type this properly", "what type should this be", "this has any", or
  "help with generics".
allowed-tools: Read Grep Glob Bash(npm:*) Bash(npx:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (target file + direct imports for type context)
Forbidden: full codebase read; introducing any new `any` casts as fixes
Sufficiency floor: target TypeScript file with type issues
Result format: improved TypeScript definitions (no any casts) + summary of errors fixed
Security: external calls: tsc --noEmit (local); input trust: system

Improve TypeScript types for: `$ARGUMENTS`

## Process

1. Read the target file and identify typing gaps.
2. Check `tsconfig.json` for `strict`, `noImplicitAny`, and other relevant flags.
3. Run `npm run typecheck` (or `tsc --noEmit`) to see current errors.

## Common Fixes

### Replace `any`
- Use `unknown` when the type is truly unknown — forces narrowing before use
- Use a union type when there are finite possibilities: `string | number | null`
- Use a generic `<T>` when the caller knows the type
- Use `Record<string, unknown>` for arbitrary objects

### Narrow instead of cast
```typescript
// Bad: forces the type, hides bugs
const user = data as User;

// Good: validates at runtime
if (isUser(data)) { /* data is User here */ }
```

### Derive types from data
```typescript
// Bad: parallel type definition that can drift
type Status = 'active' | 'archived';
const STATUSES = ['active', 'archived'];

// Good: single source of truth
const STATUSES = ['active', 'archived'] as const;
type Status = typeof STATUSES[number];
```

### Generic utilities
- `Partial<T>` — all properties optional (useful for update payloads)
- `Required<T>` — all properties required
- `Pick<T, K>` — subset of properties
- `Omit<T, K>` — all except some properties
- `ReturnType<typeof fn>` — type of a function's return value
- `Parameters<typeof fn>` — tuple of parameter types

### Discriminated unions for state
```typescript
type Result<T> =
  | { ok: true; data: T }
  | { ok: false; error: string };
```

## Rules
- Don't use `@ts-ignore` or `@ts-expect-error` to silence errors — fix the underlying type.
- Don't add types to code you didn't change.
- Prefer `interface` for object shapes that may be extended; `type` for unions/intersections.
