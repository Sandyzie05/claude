---
name: dockerfile-review
description: Review a Dockerfile for correctness, size, security, and cache efficiency. Use when the user shares a Dockerfile, adds one, or asks "why is my image huge / slow to build / failing in CI."
---

# Dockerfile Review

Use this skill to audit a Dockerfile before it ships.

## Review Checklist

### Base image
- [ ] Pinned to a specific digest (`image:tag@sha256:...`) or at minimum a specific version (not `:latest`)
- [ ] Uses a slim/distroless/alpine variant unless there's a good reason
- [ ] Not EOL (e.g., `python:3.8` — dead as of 2024)

### Build correctness
- [ ] Multi-stage build for compiled languages (Go, Rust, Java, TypeScript with build)
- [ ] Final stage doesn't carry build toolchains (gcc, node_modules dev deps, pip cache)
- [ ] `WORKDIR` set explicitly (don't rely on `/` default)
- [ ] `ENTRYPOINT` uses exec form `["/app"]`, not shell form
- [ ] Healthcheck defined or explicit comment "runtime provides health"

### Layer cache efficiency
- [ ] Package manifests (`package.json`, `requirements.txt`, `go.mod`) copied BEFORE source
- [ ] Dependencies installed in their own layer
- [ ] Source copied last
- [ ] `--mount=type=cache` used for package caches if BuildKit available

### Security
- [ ] `USER <non-root>` in the final stage (not running as root)
- [ ] No secrets in layers (check `--build-arg` usage; use `--mount=type=secret`)
- [ ] `.dockerignore` exists and excludes `.git`, `.env`, `node_modules`, secrets
- [ ] No `curl | sh` patterns for installing tools
- [ ] Final image doesn't contain package managers (apt, pip) if not needed at runtime

### Size
- [ ] Temporary files cleaned in the same RUN (`apt-get install ... && rm -rf /var/lib/apt/lists/*`)
- [ ] No `ADD` when `COPY` would do (unless extracting tar or URL with checksum)
- [ ] Node: `npm ci --omit=dev` not `npm install`
- [ ] Python: `pip install --no-cache-dir`

## Workflow

1. `docker build --progress=plain .` — capture layer sizes
2. `docker image history <image>` — show layer inflation
3. If `dive` is available, use it for interactive layer inspection
4. `docker scout cves <image>` or `trivy image <image>` for vulns
5. Walk the checklist; flag failures with file:line + fix diff
6. Estimate size reduction if fixes applied

## Output Format

```
Base image: <image:tag> — <slim/standard/huge>
Size now: <MB>, target: <MB>, savings: <MB>
CVE count (critical/high): <n/n>
Top findings:
  1. <line> — <issue> — <fix>
Recommendation: <ship / iterate / block>
```
