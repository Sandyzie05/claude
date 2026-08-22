---
name: mock-gen
description: >
  Generate test mocks, stubs, and fakes for services, APIs, or modules. Use when
  the user says "generate a mock", "mock this service", "stub this dependency",
  or "create a test double". Produces mocks that match the real interface exactly.
allowed-tools: Read Grep Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (interface/class definition file and direct imports)
Forbidden: full codebase scan for mock patterns
Sufficiency floor: name or path of service/class/module to mock
Result format: mock code (vi.mock/jest.mock/stub class with factory functions)
Security: external calls: none; input trust: system

Generate mocks/stubs for: `$ARGUMENTS`

## Process

1. Read the real interface/class/module to be mocked.
2. Read existing test files to understand the mock pattern used in this project (vi.mock, jest.mock, manual mocks, etc.).
3. Generate the mock matching that exact pattern.

## Mock Types

### Vitest / Jest Module Mock
```typescript
vi.mock('~/lib/db', () => ({
  getDb: vi.fn().mockResolvedValue(mockDb),
}));
```

### Manual Stub Class (for constructor injection)
```typescript
const mockService: jest.Mocked<ChatService> = {
  getChatWithMessages: jest.fn(),
  createChat: jest.fn(),
  deleteChat: jest.fn(),
  // ... all interface methods
};
```

### Fake Implementation (for complex behavior)
- A simplified but real implementation that operates on in-memory data
- Use when mock return values would need complex conditional logic
- Name it `FakeChatService`, `InMemoryDb`, etc.

### HTTP Mock (msw / nock)
```typescript
server.use(
  http.get('/api/v1/chats/:id', ({ params }) => {
    return HttpResponse.json({ ... });
  })
);
```

## Rules
- **Mock at the boundary** — only mock external I/O (DB, HTTP, filesystem, time). Never mock your own pure functions.
- **Type-safe mocks** — use `jest.Mocked<T>` or `vi.Mocked<T>` so TypeScript catches interface drift.
- **Reset between tests** — `beforeEach(() => vi.clearAllMocks())` to prevent state leakage.
- **Verify calls** — assert that mocks were called with the expected arguments, not just that they were called.
- Include a factory function (`createMockChatService()`) that returns a fresh mock with sensible defaults.
