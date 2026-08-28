---
name: ui-ux-pro-max
description: >
  Design-intelligence for building professional UI/UX — generates design
  systems (color palettes, typography pairings, component patterns,
  accessibility guidance, anti-pattern warnings) across many product
  categories. Use when the user says "ui-ux-pro-max", asks to design/revamp a
  UI, pick a color/type system, or wants design-system recommendations.
  This is a reference wrapper — the engine is an external MIT tool, not
  vendored here (see below).
---

Upstream (third-party, MIT): https://github.com/nextlevelbuilder/ui-ux-pro-max-skill

This skill is **not bundled** in this kit: it ships a large dataset (192 product
categories, 79 UI styles, 192 palettes, 74 type pairings) and its own CLI
installer with an update channel, so vendoring a copy here would rot. Install it
from upstream instead — it supports Claude Code, Cursor, Windsurf, opencode, and
others.

## Install

```bash
npm install -g ui-ux-pro-max-cli
uipro init --ai claude      # or: --ai opencode / --ai cursor / ...
```

`uipro init` writes the platform-specific skill files (e.g. into `.claude/skills/`)
so the harness auto-discovers it. After that, it activates when you request UI/UX
work, or via the tool's own explicit command.

## When to reach for it vs. hand design

- **Use it** for greenfield design-system decisions: what palette/type/spacing
  system fits this product category, component patterns, accessibility defaults.
- **Hand-design** for small, local structural UX fixes in an existing app (nav,
  collapsing long lists, fixing a broken form) where matching the codebase's
  existing look matters more than generating a new system.

## Guardrails

- It's a third-party tool with a global npm install and a CLI that writes files
  into the repo. Confirm the install + `uipro init` with the user before running
  in auto mode — it is an outward-facing install and a repo mutation.
- Review generated design tokens against the app's existing theme before
  applying; don't let a generated system silently override an established look.
