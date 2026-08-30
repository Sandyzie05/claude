# MCP server troubleshooting

A short runbook for the two most common ways a locally-configured MCP server silently
breaks, generalized from real incidents (not tied to any particular vendor). `make doctor`
automates the checks below where it can.

## Symptom: server fails immediately with "connection closed" / exits right away

If the server's `command` wraps something that itself depends on a **local background
process** (most commonly `docker run ...`, but the same applies to any daemon the command
shells out to), the MCP server can only be as healthy as that dependency.

**Check first, before touching the MCP config at all:**

```bash
docker info >/dev/null 2>&1 && echo "docker daemon up" || echo "docker daemon down"
```

If it's down, start it and reconnect (`/mcp` or restart the harness) — don't assume the
server config itself is broken until you've ruled this out. Any `command`/`args` entry
that shells out to `docker run`, a local database, or another daemon has the same failure
shape: connection refused/closed the instant the harness spawns it.

## Symptom: server connects but every call fails with a 400/401 about a malformed or missing Authorization header

This almost always means an environment-variable reference in the server's config
(`"Authorization": "Bearer ${SOME_TOKEN}"` or similar) didn't actually resolve — the
literal, unexpanded string (or an empty string) got sent as the header.

**Checklist:**

1. Confirm the exact variable name the config expects (read the server's own `.mcp.json`
   / config entry — don't guess from memory).
2. Confirm that variable is actually set **in the environment the harness starts from**,
   not just somewhere in your shell config:
   ```bash
   [ -n "$THE_VAR_NAME" ] && echo "set" || echo "NOT set"
   ```
   A var can be defined in one shell rc file (`~/.zshrc.local`, `~/.bashrc.d/*`, etc.) that
   isn't sourced by the file your GUI app / harness actually loads — "I set it" and "it's
   set in this process" are different claims. Verify, don't assume.
3. If you have multiple tokens for similar-looking targets (e.g. a cloud/public endpoint
   vs. a private/enterprise one), double-check you're aliasing the **right one** — matching
   by the config's actual hostname/endpoint, not by which token you set up most recently.
4. After fixing the env var, remember most harnesses only read environment variables at
   **process start** — a running session won't pick up a newly-exported var until you
   restart it (or explicitly reconnect the server, if your harness supports that).

## General hygiene

- Re-run an inventory of configured MCP servers periodically (`make doctor` does a basic
  version of this). A server nobody uses anymore still costs tool-listing overhead and
  adds noise the next time something breaks and you're trying to figure out what changed.
- Some connectors are provisioned centrally by a shared account/workspace rather than
  added individually — if you can't find a "remove" option for one, check whether it's
  managed upstream before spending time trying to disable it from local config. There may
  be nothing to fix on your end.
- Prefer fixing the root cause (start the daemon, set the right env var) over silently
  removing a server you actually need just because it's inconvenient to debug.
