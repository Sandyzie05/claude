---
description: Save a non-obvious learning from this session to MemPalace (portable across tools).
argument-hint: "<what to remember>"
---

Requires the MemPalace MCP server configured in this opencode install (not bundled here — add it
under the `mcp` key in your opencode.json, then check the exact tool names it exposes; they won't
match Claude Code's `mcp__plugin_*__...` naming).

Save this learning to MemPalace. Input: $ARGUMENTS

## Execution

1. Classify as one of:
   - **correction** — I corrected you on something
   - **pattern** — a working approach worth repeating
   - **fact** — a project/infra fact that will matter later
   - **relationship** — an entity graph fact (X → verb → Y)
2. Write via the right MCP tool:
   - correction/pattern → `mempalace_diary_write` (AAAK-compressed, topic="learning")
   - fact → `mempalace_add_drawer` (wing=wing_user, room=inferred-topic)
   - relationship → `mempalace_kg_add` (subject/predicate/object)
3. Confirm back: what was saved, where, and one-line why it'll be useful.

**Do NOT** echo secrets, PATs, session IDs, or full file contents into MemPalace. Summarize.
