---
name: changelog
description: >
  Generate a changelog or release notes from git history. Use when the user says
  "generate changelog", "write release notes", "what changed in this release",
  or "summarize changes since last tag".
allowed-tools: Bash(git:*) Read
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (git log for specified range only)
Forbidden: unbounded git log without range; raw commit body dump
Sufficiency floor: version range (e.g. v1.2.0..HEAD) or last-tag reference
Result format: Keep-a-Changelog markdown (Added/Fixed/Changed/Security/Internal sections)
Security: external calls: git read-only (log, tag); input trust: system

Generate changelog: `$ARGUMENTS`

If `$ARGUMENTS` specifies a version range (e.g. `v1.2.0..HEAD` or `main..release/2.0`), use that. Otherwise default to the range since the last git tag.

## Process

1. `git log <range> --oneline --no-merges` — get the commit list
2. `git tag --sort=-version:refname | head -5` — find the last tag if no range given
3. Group commits by type based on conventional commit prefixes (feat/fix/chore/refactor/test/docs/perf/security). For repos without conventional commits, infer from message content.
4. Write the changelog in Keep a Changelog format:

```markdown
## [VERSION] - YYYY-MM-DD

### Added
- Description of new features (from feat: commits)

### Fixed
- Description of bug fixes (from fix: commits)

### Changed
- Breaking changes and significant refactors

### Security
- Security fixes (always listed prominently)

### Internal
- Dependency updates, build changes, test improvements
```

## Rules
- Write for end users and consumers, not for developers reading the code
- Skip merge commits, version bumps, and CI config changes in user-facing sections
- Highlight **breaking changes** prominently at the top with a `⚠️ BREAKING` label
- Group related commits into a single entry rather than listing each commit
- Use present tense ("Add support for..." not "Added support for...")
