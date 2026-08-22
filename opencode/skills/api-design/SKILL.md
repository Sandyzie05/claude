---
name: api-design
description: >
  Design or review REST API endpoints — resource modeling, URL structure, request/
  response schemas, error codes, auth, and versioning. Use when the user says
  "design an API", "what should this endpoint look like", "review my API design",
  or "help me model this resource".
allowed-tools: Read Grep Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (API description, relevant existing endpoints)
Forbidden: full codebase read, returning raw source files
Sufficiency floor: API description or existing endpoints/schemas to review
Result format: structured specification (routes, request/response schemas, error codes, auth)
Security: external calls: none; input trust: system

Design or review API: `$ARGUMENTS`

## Design Principles

### Resource Modeling
- Resources are nouns, not verbs: `/chats` not `/getChats`
- Nested resources for ownership: `/projects/:id/chats` only when the child can't exist without the parent
- Flatten when nesting > 2 levels deep
- Actions that don't map to CRUD use POST with a verb suffix: `POST /workflows/:id/terminate`

### HTTP Methods
| Intent | Method | Success Code |
|--------|--------|-------------|
| Fetch collection | GET | 200 |
| Fetch one | GET | 200 |
| Create | POST | 201 |
| Full replace | PUT | 200 |
| Partial update | PATCH | 200 |
| Delete | DELETE | 204 |
| Long-running action | POST | 202 |

### Error Codes
- **400** Bad Request — invalid input, schema violation
- **401** Unauthenticated — no/invalid token
- **403** Forbidden — authenticated but not authorized
- **404** Not Found — resource missing *or* user doesn't own it (prevents enumeration)
- **409** Conflict — duplicate, state conflict
- **422** Unprocessable — valid JSON but business rule violation
- **429** Rate Limited — include `Retry-After` header
- **500** Internal — never leak internal details

### Auth & Security
- Every endpoint that returns user data must filter by `userId` — never trust client-supplied owner IDs
- Password/token never in URL params or query string — use headers or body
- Rate limit mutating endpoints

### Schema Design
- Consistent field names (camelCase for JSON)
- ISO 8601 for all timestamps
- Null vs omitted: use `null` for "known absent", omit for "not applicable"
- IDs as strings (not numbers) to future-proof

## Output
Provide: route definition, request schema, success response schema, error responses, auth requirement, and any open questions.
