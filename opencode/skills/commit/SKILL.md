---
name: commit
description: >
  Create a well-formatted semantic git commit. Use when the user says "commit",
  "make a commit", "commit my changes", or "write a commit message". Stages
  relevant files, writes a conventional commit message, and creates the commit.
disable-model-invocation: false
allowed-tools: Bash(git:*) Read Glob
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (git status, git diff, git log --oneline only)
Forbidden: reading full file contents of unchanged files, loading entire repository
Sufficiency floor: working tree with staged or unstaged changes
Result format: commit confirmation (hash + subject line)
Security: tool scope: git read + commit (no push, no force); external calls: none; input trust: system

Create a git commit for the current changes following these steps:

1. Run `git status` and `git diff` (staged + unstaged) to understand what changed.
2. Run `git log --oneline -5` to match the repo's existing commit style.
3. Stage only files relevant to the logical change (prefer specific files over `git add -A`). Never stage `.env`, secrets, or large binaries.
4. Write a commit message:
   - Subject line: imperative mood, ≤72 chars, no trailing period. Use conventional prefix if the repo uses them (feat/fix/chore/refactor/test/docs).
   - Body (if needed): explain *why*, not *what*. Wrap at 72 chars.
   - Append: `Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>`
5. Create the commit using a HEREDOC to preserve formatting.
6. Confirm success with `git status`.

If `$ARGUMENTS` is provided, treat it as extra context or a hint for the message.

Never amend published commits. Never skip hooks (`--no-verify`). If a hook fails, fix the root cause and retry with a new commit.
