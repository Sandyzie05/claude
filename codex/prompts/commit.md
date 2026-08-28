---
description: Create a well-formatted conventional git commit for the current changes.
argument-hint: "<optional scope/subject hint>"
---

Create a semantic git commit. Hint (optional): $ARGUMENTS

1. Inspect only: `git status`, `git diff`, `git log --oneline -5` (match the repo's message style). Do NOT read full contents of unchanged files.
2. Stage the relevant files (not unrelated noise).
3. Write a conventional message: `type(scope): subject` + a short body explaining *why*.
4. Commit. Do NOT push or force. If on the default branch, create a branch first.
