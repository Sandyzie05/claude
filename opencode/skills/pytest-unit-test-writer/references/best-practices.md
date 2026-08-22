# Best Practices Checklist (Concise)

Use this checklist to keep unit tests high quality and focused on behavior.

- Keep tests small and focused; verify one behavior per test.
- Use descriptive, intention-revealing test names.
- Follow Arrange-Act-Assert to make intent obvious.
- Prefer testing behavior and outputs over internal implementation details.
- Include edge cases, boundary values, and error paths.
- Use fixtures for reusable setup; keep setup minimal and local.
- Use mocks/stubs to isolate the unit and avoid slow or flaky dependencies.
- Keep tests deterministic, fast, and independent.
- Use parametrization for input matrices and data-driven coverage.
- Treat tests like production code: readable, maintainable, and refactorable.
- Use coverage as a guide, not a goal; prioritize meaningful assertions.
- Run tests frequently and integrate them into CI for fast feedback.
