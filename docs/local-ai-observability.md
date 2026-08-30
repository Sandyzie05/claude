# Local AI stack observability (LiteLLM + Jaeger + Prometheus + Grafana)

How to add model routing/instrumentation and a full observability layer in front of a
native (no Docker) Ollama + [opencode](https://opencode.ai) setup on macOS, without touching
Ollama or opencode's own lifecycle. Everything here runs as `brew services` or a personal
`launchd` agent — reversible, no system-level daemons, no containers.

This is a personal-machine runbook, not a repo feature — nothing here is wired into
`install.sh`/`Makefile`. Kept in `docs/` because the design decisions and failure modes are
reusable on any Mac running this kind of local-first setup.

## Architecture

```
opencode  ──chat──▶  LiteLLM (:4000)  ──chat──▶  Ollama (:11434)
                          │
                          ├── /metrics/  ──scrape──▶ Prometheus (:9090) ──┐
                          │                                                ├──▶ Grafana (:3000)
                          └── OTLP traces ──▶ Jaeger (:4317/:4318, UI :16686) ──┘
```

| Service    | Port(s)                          | Run as                          |
|------------|-----------------------------------|----------------------------------|
| Ollama     | 11434                             | (unchanged, whatever you had)   |
| LiteLLM    | 4000 (chat + `/metrics/`)         | `launchd` agent (pipx install)  |
| Jaeger     | 16686 (UI), 4317/4318 (OTLP)      | `launchd` agent (native binary) |
| Prometheus | 9090                              | `brew services`                 |
| Grafana    | 3000                              | `brew services`                 |

## Design decisions & trade-offs

**Verify the current wiring before assuming it exists.** Don't take "both processes are
running" as proof they're integrated — check the actual config/model list. On the machine
this was built on, `opencode` and `ollama` were both running side by side, but opencode was
talking to its own hosted cloud router (OpenCode Zen), not to local Ollama at all. `opencode
models` (what's actually selectable) is ground truth; `ps` is not.

**LiteLLM's main value here is the observability hook, not compatibility.** Ollama already
speaks an OpenAI-compatible API; opencode can already call it directly. If you only ever run
one local backend and never need routing/fallback across providers, LiteLLM is optional
overhead (one more hop, one more service). It earns its place here because it's a single
clean point to capture token/cost/latency and to emit OTel traces — instrumenting opencode or
Ollama directly for the same data would be much more work.

**No separate OTel Collector.** The obvious "textbook" shape is app → OTel Collector → fan
out to Jaeger + Prometheus. Skipped it here because both endpoints already speak the export
format directly: Jaeger has had a built-in OTLP receiver since v1.35 (no collector needed in
front of it), and LiteLLM has a native `prometheus` callback that serves `/metrics` itself
(no collector needed to convert anything). Cuts one whole service and one whole failure mode
out of the stack. Add a collector back later only if you need multi-destination fan-out,
sampling/processing, or a second app that doesn't speak OTLP natively.

**Jaeger uses in-memory storage.** Zero-config Jaeger v2 (no `--config` flag) uses memory
storage — traces vanish on restart. That's fine for a personal dev box where you're looking
at "what just happened," not running an audit trail. If you want traces to survive restarts,
that requires a real `--config` with a Badger or Elasticsearch backend — not done here,
deliberately out of scope for a first pass.

**No auth anywhere.** Everything binds to localhost only, single-user machine, so LiteLLM has
no master key and Grafana/Prometheus/Jaeger use their installed defaults. This is *not* safe
to expose beyond localhost as-is — if you ever bind any of these to `0.0.0.0` or forward a
port, add auth first.

## Setup steps

Ports and paths below assume macOS + Homebrew + `pipx`. Replace `$HOME` literally; don't
assume your username matches any example output.

### 0. Verify opencode is actually pointed at Ollama

```bash
opencode models | grep ollama
```

If nothing prints, opencode isn't configured to see Ollama yet. Add a custom OpenAI-compatible
provider to `~/.config/opencode/opencode.jsonc` (there is no built-in `"ollama"` provider id —
confirmed against opencode's official docs):

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama (local)",
      "options": { "baseURL": "http://localhost:11434/v1" },
      "models": {
        "llama3.2:latest": { "name": "Llama 3.2" }
      }
    }
  }
}
```

Model keys must match `ollama list` tags exactly — no auto-discovery. Verify with
`opencode run -m ollama/<tag> "..."` before moving on. Note: `opencode run` (headless) will
auto-reject any tool-call permission it can't interactively prompt for — that's expected
sandboxing, not a wiring bug; use the interactive TUI or a plain non-tool-triggering prompt to
sanity-check.

### 1. Install LiteLLM

```bash
brew install pipx
pipx ensurepath        # then open a new shell so PATH picks it up
pipx install 'litellm[proxy]'
```

`~/.config/litellm/config.yaml`:

```yaml
model_list:
  - model_name: llama3.2
    litellm_params:
      model: ollama_chat/llama3.2:latest
      api_base: http://localhost:11434

litellm_settings:
  callbacks: ["otel", "prometheus"]
  require_auth_for_metrics_endpoint: false
```

`ollama_chat/<tag>` is LiteLLM's native Ollama integration (talks straight to Ollama's own
API on :11434, no `/v1` shim needed). Add one `model_list` entry per Ollama model you want
routable — same "no auto-discovery" limitation as opencode.

`litellm[proxy]` does **not** pull in everything the `otel`/`prometheus` callbacks need. Start
the service and watch `litellm.err.log`; for each `ModuleNotFoundError: No module named 'X'`,
run `pipx inject litellm X` and restart. On this build, the missing set was: `grpcio`,
`prometheus_client`, `opentelemetry-api`, `opentelemetry-sdk`,
`opentelemetry-exporter-otlp-proto-grpc`.

`~/Library/LaunchAgents/com.litellm.proxy.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.litellm.proxy</string>
  <key>ProgramArguments</key>
  <array>
    <string>PATH_TO/litellm</string>              <!-- `which litellm`, usually ~/.local/bin/litellm -->
    <string>--config</string>
    <string>PATH_TO/.config/litellm/config.yaml</string>
    <string>--port</string>
    <string>4000</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>OTEL_EXPORTER</key><string>otlp_grpc</string>
    <key>OTEL_ENDPOINT</key><string>http://localhost:4317</string>
  </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>PATH_TO/Library/Logs/litellm.log</string>
  <key>StandardErrorPath</key><string>PATH_TO/Library/Logs/litellm.err.log</string>
</dict>
</plist>
```

```bash
plutil -lint ~/Library/LaunchAgents/com.litellm.proxy.plist   # verify BEFORE loading
launchctl load ~/Library/LaunchAgents/com.litellm.proxy.plist
curl -s http://localhost:4000/v1/chat/completions -H "Content-Type: application/json" \
  -d '{"model":"llama3.2","messages":[{"role":"user","content":"say hi"}]}'
```

Then flip opencode's `baseURL` to `http://localhost:4000/v1` and rename its `models` map keys
to match LiteLLM's short `model_name` aliases (they're deliberately not the same string as the
raw Ollama tag).

### 2. Install Jaeger (no official Homebrew formula)

```bash
curl -LO https://github.com/jaegertracing/jaeger/releases/download/v2.20.0/jaeger-2.20.0-darwin-arm64.tar.gz
tar xzf jaeger-2.20.0-darwin-arm64.tar.gz
mkdir -p ~/bin && mv jaeger-2.20.0-darwin-arm64/jaeger ~/bin/jaeger
```

Run it once in the foreground first to read its own startup log — it prints the real bound
addresses (OTLP grpc/http, query UI) with zero flags, since v2 uses an embedded default
config. Don't hardcode ports from any doc/blog without checking this against your actual
downloaded version.

`~/Library/LaunchAgents/com.jaeger.aio.plist` — same shape as the LiteLLM plist, single
`ProgramArguments` entry pointing at `~/bin/jaeger`, no flags, `RunAtLoad`+`KeepAlive`.

```bash
launchctl load ~/Library/LaunchAgents/com.jaeger.aio.plist
curl -s "http://localhost:16686/api/services"   # should list "jaeger" (+ "litellm" after a chat call)
```

### 3. Prometheus

```bash
brew install prometheus
```

Add a scrape job to whatever `brew --prefix prometheus`'s config points at
(`/opt/homebrew/etc/prometheus.yml` on Apple Silicon):

```yaml
scrape_configs:
  - job_name: "prometheus"
    static_configs: [{ targets: ["localhost:9090"] }]
  - job_name: "litellm"
    metrics_path: /metrics/          # trailing slash — see gotcha below
    static_configs: [{ targets: ["localhost:4000"] }]
```

```bash
brew services start prometheus
curl -s "http://localhost:9090/api/v1/targets"   # both jobs should show "health":"up"
```

### 4. Grafana

```bash
brew install grafana
```

Provision datasources instead of clicking through the UI — check
`grep -i provisioning /opt/homebrew/etc/grafana/grafana.ini` first, the default is
`conf/provisioning` relative to Grafana's `homepath` (`/opt/homebrew/opt/grafana/share/grafana`
on Apple Silicon):

```yaml
# .../conf/provisioning/datasources/local.yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://localhost:9090
    isDefault: true
  - name: Jaeger
    type: jaeger
    access: proxy
    url: http://localhost:16686
```

```bash
brew services start grafana
curl -s -u admin:admin http://localhost:3000/api/datasources   # confirms both registered
```

Default login `admin`/`admin` at `http://localhost:3000`, forces a password change on first
real UI visit.

## Gotchas hit while building this

- **`curl -s` swallows everything** — redirects, connection refusals, and slow starts all
  print nothing. The instant `-s` comes back empty, switch to `curl -v` rather than re-running
  `-s` in a loop.
- **`/metrics` 307-redirects to `/metrics/`** (trailing slash) — LiteLLM's ASGI mount, not a
  bug. Prometheus's Go HTTP client follows the redirect fine; `curl` needs `-L`.
- **A `launchctl load` "Input/output error 5"** almost always means the plist file doesn't
  actually exist yet (a heredoc that silently wasn't run, wrong path, etc.), not a syntax
  problem. Always `plutil -lint <path>` **and** confirm the file exists before loading.
- **`litellm[proxy]`'s extras don't include everything its own callbacks need** — expect to
  `pipx inject litellm <module>` iteratively, reading `litellm.err.log` after each restart
  rather than trying to guess the full dependency set up front.
- **Don't hit `/health` on a LiteLLM proxy with many large local models** — it pings every
  configured model, and if your combined model sizes exceed RAM, that's serial swap-thrashing,
  not a hang bug. Hit `/v1/chat/completions` with one specific model instead.

## Gaps / future work

- **OpenCode's own agent loop isn't traced.** Everything above only captures LLM *calls*
  (via LiteLLM). Tool invocations, planning steps, and sub-agent behavior inside opencode
  itself aren't in Jaeger. OpenCode has an *experimental* OTel hook
  (`experimental.openTelemetry` in `opencode.jsonc` + a community exporter plugin like
  `opencode-plugin-otel`) that would close this gap at session/turn granularity (not deep
  tool-call-internal spans) — not wired up yet. As a low-effort fallback without any plugin,
  opencode already logs per-turn token/cost into its local SQLite db
  (`~/.local/share/opencode/opencode.db`, same data `opencode stats` reads) — could be scraped
  into Prometheus with a small script if the OTel plugin turns out to be too flaky.
- **No trace persistence.** Jaeger's in-memory storage means a `launchctl unload`/reboot loses
  history. Needs a real backend (Badger for single-node persistence, or Elasticsearch) via
  Jaeger's `--config` if you want to keep traces long-term.
- **No auto-discovery of new local models.** Every `ollama pull` requires one manual line in
  both `litellm/config.yaml` and `opencode.jsonc`. Neither tool currently reads Ollama's
  `/api/tags`/`/v1/models` automatically for this purpose (as of the versions used here) —
  worth re-checking on future upgrades in case that changes.
- **No auth on any of these services.** Fine at localhost-only; revisit before exposing
  anything beyond loopback (LiteLLM master key, Grafana real credentials, etc.).
- **No dashboards built yet** — datasources are wired but Grafana has no saved dashboards for
  token usage / latency / cost. LiteLLM's Prometheus metrics + a community LiteLLM Grafana
  dashboard JSON would be the fastest way to fill this in.
