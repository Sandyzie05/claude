---
name: pytest-unit-test-writer
description: Write high-quality Python unit tests with pytest, emphasizing correctness, clarity, and maintainability over test count. Use when asked to design, improve, or review unit tests, test strategy, pytest fixtures/mocking, or edge-case coverage for Python code.
---

# Pytest Unit Test Writer

## Overview

Produce high-quality, maintainable pytest unit tests that focus on behavior and reliability rather than quantity. Prefer small, readable tests that communicate intent and fail for the right reasons. When needed, load `references/best-practices.md` for a concise checklist based on the requested guidance source.

## Workflow

1. Understand the unit under test
- Identify the public interface and expected behaviors.
- Note external dependencies and side effects.

2. Enumerate behaviors and boundaries
- List primary success paths.
- Add edge cases, error paths, and boundary values.

3. Plan the minimal set of high-value tests
- Prefer one behavior per test.
- Use parametrization for variant inputs.

4. Isolate dependencies
- Replace IO, network, and time with fixtures and mocks.
- Keep fixture scope as small as possible.

5. Implement with pytest idioms
- Use Arrange-Act-Assert.
- Use `pytest.raises` for exceptions.
- Use `tmp_path`, `monkeypatch`, and fixtures for environment control.

6. Validate test quality
- Ensure tests are deterministic, fast, and independent.
- Avoid testing implementation details when behavior is sufficient.
- Keep assertions tight and readable.

## Pytest Patterns

- Prefer `@pytest.mark.parametrize` for input matrices.
- Use fixtures to remove duplication; keep them focused.
- Use `capsys` for stdout/stderr capture.
- Use `pytest.raises` with the narrowest exception type.

## Quality Gates

- Each test verifies one behavior and has a descriptive name.
- Tests run without external network or persistent state.
- Mocks/stubs are used only when necessary to isolate the unit.
- The suite reads as documentation for expected behavior.

## References

- Read `references/best-practices.md` when you need the specific quality checklist and reminders derived from the source guidance.
