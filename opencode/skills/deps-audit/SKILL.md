---
name: deps-audit
description: >
  Audit project dependencies for security vulnerabilities, outdated packages,
  unused dependencies, or license issues. Use when the user says "audit
  dependencies", "check for vulnerabilities", "find unused packages", "update
  dependencies", or "what needs upgrading".
allowed-tools: Read Bash(npm:*) Bash(npx:*) Glob Agent
---

## Context Contract
Role: orchestrator
Fetch strategy: summaries-only (package.json summary — sub-agents run npm audit/outdated)
Forbidden: full node_modules content in orchestrator context; raw npm audit JSON dump
Sufficiency floor: project root with package.json; npm and npx in PATH
Result format: consolidated report (CVEs table, outdated packages, unused deps list, license flags) + recommendation
Security: external calls: npm registry (explicit-consent — makes network calls); input trust: system

Audit dependencies: `$ARGUMENTS`

## Orchestrator Pattern

All four audit steps are **independent** — dispatch them as parallel sub-agents so they run simultaneously, then synthesize the combined report. Each sub-agent runs one command, reports findings, and exits. The parent (you) merges results.

## Step 1 — Dispatch four parallel sub-agents

Spawn all four in a single message using the Agent tool. Pass each sub-agent its exact task:

**Sub-agent A — Security CVEs:**
```
Run: npm audit --audit-level=moderate
Report back: every Critical and High finding with package name, CVE ID, severity, whether a fix is available, and your assessment of whether the vulnerable code path is reachable in this app.
Output format: bulleted list, Critical findings first.
```

**Sub-agent B — Outdated packages:**
```
Run: npm outdated
Report back: classify each outdated package as:
- Patch (safe, apply now)
- Minor (usually safe, check changelog)
- Major (breaking changes likely — plan separately)
Output format: table with columns: package | current | latest | update type | recommended action
```

**Sub-agent C — Unused dependencies:**
```
Run: npx depcheck
Before flagging a package as unused: search for it in source files including dynamic requires, package.json scripts, and config files — some packages are peer deps or CLI tools.
Report back: list of unused packages with confidence level (certain vs likely).
```

**Sub-agent D — License compliance:**
```
Run: npx license-checker --summary --excludePrivatePackages
Flag any: GPL, AGPL, LGPL (may require open-sourcing your code), or unlicensed packages.
Report back: flagged licenses with package names.
```

## Step 2 — Synthesize combined report

Collect all four sub-agent outputs and produce a single report:

### Security (from sub-agent A)
- **Critical/High CVEs**: package | CVE ID | severity | fix available | recommendation

### Outdated Packages (from sub-agent B)
- Table: package | current | latest | update type | action

### Unused Dependencies (from sub-agent C)
- List with confidence level

### License Issues (from sub-agent D)
- Flagged packages and licenses

### Overall Recommendation
One of:
- **Safe to update now** — only patch/minor updates, no CVEs, clean licenses
- **Needs planning** — major updates or CVEs requiring coordinated changes
- **Blocked** — critical CVE with no available fix, or license conflict requiring legal review
