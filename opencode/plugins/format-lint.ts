// Formats/lints a file right after it's written or edited.
// Ported from a Claude Code PostToolUse(Write|Edit|MultiEdit) hook.
// UNVERIFIED against a live opencode install: confirm the write/edit tool's
// arg name is `filePath` (not `path` or `file`) for your opencode version.
import type { Plugin } from "@opencode-ai/plugin"

export const FormatLint: Plugin = async ({ $ }) => {
  return {
    "tool.execute.after": async (input, output) => {
      if (input.tool !== "write" && input.tool !== "edit") return

      const filePath = output?.args?.filePath
      if (!filePath) return

      const payload = JSON.stringify({ tool_input: { file_path: filePath } })
      const scriptPath = new URL("../scripts/format-lint.sh", import.meta.url).pathname

      try {
        const result = await $`echo ${payload} | ${scriptPath}`.quiet()
        const stdout = result.stdout?.toString?.().trim()
        if (stdout) console.log(`[format-lint] ${stdout}`)
      } catch {
        // fail open — never block on lint/format errors
      }
    },
  }
}
