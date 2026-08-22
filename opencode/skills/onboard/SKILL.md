---
name: onboard
description: >
  Generate an onboarding guide for a codebase, or help a developer get oriented
  in an unfamiliar repo. Use when the user says "help me understand this repo",
  "I'm new to this codebase", "create an onboarding guide", or "explain how this
  project works".
allowed-tools: Read Glob Bash(git:*) Bash(npm:*) Grep
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (README, package.json, CLAUDE.md, top-level directory structure — bounded)
Forbidden: deep recursive codebase read; reading more than 10 source files
Sufficiency floor: project root (README, package.json, CLAUDE.md, directory listing)
Result format: structured onboarding guide (purpose, architecture overview, setup steps, key concepts, common tasks, gotchas)
Security: external calls: none; input trust: system

Generate onboarding guide: `$ARGUMENTS`

## Discovery Process

1. Read `README.md`, `CLAUDE.md`, `package.json` (or equivalent) to understand the stated purpose
2. Map the directory structure (top 2 levels)
3. Find entry points: main files, route definitions, server bootstrap
4. Identify the tech stack: framework, database, message queue, auth
5. Find the test setup: test framework, how to run tests
6. Check `docker-compose.yml` or similar for local dev infrastructure

## Onboarding Guide Structure

### Project Purpose
One paragraph: what problem does this solve, who uses it.

### Architecture Overview
- What are the main components/services?
- How do they communicate? (HTTP, SSE, message queue, etc.)
- Draw a simple ASCII diagram of the data flow

### Directory Structure
Annotated tree of key directories — skip generated/build dirs, explain what each important dir contains.

### Local Development Setup
Step-by-step commands to go from `git clone` to a working local environment.

### Key Concepts
3-5 non-obvious concepts a new developer needs to understand:
- Important conventions (naming, error handling, auth patterns)
- Domain-specific terminology
- Architectural decisions and their rationale

### Where to Find Things
- "To add a new API endpoint, look at..."
- "Business logic for X lives in..."
- "Tests are colocated with source / in this directory..."

### Common Tasks
How to:
- Run tests
- Add a new feature (with the right files to touch)
- Debug a common class of problem

### Known Gotchas
Things that trip up new developers in this specific codebase.
