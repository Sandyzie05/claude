// Audits for leftover TODOs/stubs/syntax errors when the agent goes idle.
// Ported from a Claude Code Stop hook.
// UNVERIFIED / LIKELY INCOMPLETE: Claude Code's Stop hook can force another
// turn by exiting 2 (with a `stop_hook_active` flag to prevent infinite
// loops). There is no confirmed opencode equivalent for "reject idle, make
// the agent keep working" — `session.idle` is the closest event, but it is
// not confirmed to support blocking/continuation the same way. As shipped,
// this shim only logs the audit result; it does NOT force continuation.
// Treat it as a notification, not an enforcement mechanism, until verified.
import type { Plugin } from "@opencode-ai/plugin"

export const StopAudit: Plugin = async ({ $ }) => {
  return {
    "session.idle": async () => {
      const scriptPath = new URL("../scripts/stop-audit.sh", import.meta.url).pathname
      try {
        await $`${scriptPath}`.quiet()
      } catch (err: any) {
        const stderr = err?.stderr?.toString?.() ?? String(err)
        console.warn(`[stop-audit] possible incomplete work:\n${stderr}`)
      }
    },
  }
}
