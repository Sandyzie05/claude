// Prints a short repo-state summary at session start.
// Ported from a Claude Code SessionStart hook.
// UNVERIFIED: Claude Code auto-injects a SessionStart hook's stdout into the
// model's context. It is NOT confirmed that opencode's `session.created`
// hook does the same — this shim currently only logs to the console. If your
// opencode version exposes a way to inject a system message here (check the
// `client` argument opencode passes into the plugin factory), wire that in;
// otherwise this is visible to you but not to the model.
import type { Plugin } from "@opencode-ai/plugin"

export const SessionStart: Plugin = async ({ $ }) => {
  return {
    "session.created": async () => {
      const scriptPath = new URL("../scripts/session-env.sh", import.meta.url).pathname
      try {
        const result = await $`${scriptPath}`.quiet()
        const stdout = result.stdout?.toString?.().trim()
        if (stdout) console.log(stdout)
      } catch {
        // non-fatal
      }
    },
  }
}
