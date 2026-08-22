---
description: Show files changed on this branch vs. its base branch, for context before starting work.
---

Run this and summarize the result in one short paragraph before continuing:

```bash
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
case "$branch" in master|main) exit 0 ;; esac
base=$(git merge-base HEAD master 2>/dev/null || git merge-base HEAD main 2>/dev/null || echo "")
[ -z "$base" ] && exit 0
git diff --name-only "$base"..HEAD 2>/dev/null | head -20
```

Note: on Claude Code this ran automatically on every prompt via a `UserPromptSubmit` hook.
opencode's plugin API (as of this writing) has no equivalent event that fires per user turn,
so this is a manual command instead — run it yourself at the start of a session on a feature
branch. Re-check opencode's plugin event list occasionally in case a `prompt.submit`-style
event gets added later.
