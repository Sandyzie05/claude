// Blocks destructive bash commands before they run.
// Ported from a Claude Code PreToolUse(Bash) hook. Verified against opencode's
// documented plugin shape (tool.execute.before receives `input.tool` and
// `output.args`), but NOT yet run against a live opencode install — check the
// exact field names against your installed version before relying on this.
//
// KNOWN GAP: as of writing, opencode plugin hooks reportedly do not intercept
// tool calls made by subagents (only the primary agent). This guard will not
// protect commands a subagent runs directly. Verify this against your
// installed opencode version; do not treat this as a complete safety net.
import type { Plugin } from "@opencode-ai/plugin"

export const BashGuard: Plugin = async ({ $ }) => {
  return {
    "tool.execute.before": async (input, output) => {
      if (input.tool !== "bash") return

      const command = output?.args?.command
      if (!command) return

      const payload = JSON.stringify({ tool_input: { command } })
      const scriptPath = new URL("../scripts/bash-guard.sh", import.meta.url).pathname

      try {
        await $`echo ${payload} | ${scriptPath}`.quiet()
      } catch (err: any) {
        // Non-zero exit (2 = blocked) from bash-guard.sh surfaces here.
        const stderr = err?.stderr?.toString?.() ?? String(err)
        throw new Error(`bash-guard blocked this command:\n${stderr}`)
      }
    },
  }
}
