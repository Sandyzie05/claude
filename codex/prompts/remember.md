---
description: Persist a non-obvious learning to this project's AGENTS.md memory.
argument-hint: "<what to remember>"
---

Learning to save: $ARGUMENTS

Codex has no built-in cross-session memory store, so persist durable learnings to the project's canonical memory file (`AGENTS.md`, shared with Claude Code and opencode via symlink).

1. Classify: correction | pattern | fact | guardrail.
2. Decide if it belongs in memory at all — skip anything the code or git history already records, or anything only relevant to this one conversation.
3. Append a tight bullet under the matching section of `AGENTS.md` (create the section if absent). State the rule and the *why* in one or two lines. Convert relative dates to absolute.
4. Do NOT write secrets, tokens, session IDs, or full file contents — summarize.
5. Confirm what you saved and where.
