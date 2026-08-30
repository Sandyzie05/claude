SHELL := /bin/bash
.PHONY: help install memory-sync memory-sync-all memory-sync-global doctor scrub-check

help: ## Show this list of targets
	@echo "Targets:"
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | \
		awk 'BEGIN{FS=":.*?## "}{printf "  make %-20s %s\n", $$1, $$2}'

install: ## Symlink opencode/codex artifacts into ~/.config/opencode and ~/.codex (see install.sh)
	./install.sh

memory-sync: ## Wire AGENTS.md <-> CLAUDE.md for the current project (run from inside that repo)
	./bin/memory-sync.sh

memory-sync-all: ## Also wire GEMINI.md + .github/copilot-instructions.md for the current project
	./bin/memory-sync.sh --all

memory-sync-global: ## Wire ~/.codex + ~/.config/opencode global memory to ~/.claude/CLAUDE.md
	./bin/memory-sync.sh --global

doctor: ## Read-only health check: docker-backed MCP servers, unresolved env vars, config summary
	./bin/doctor.sh

scrub-check: ## Before committing: grep for anything employer-specific that shouldn't be in this public repo
	@echo "Scanning for employer-specific terms (adjust the pattern below for your own employer)..."
	@grep -rliE 'secret|password|api[_-]?key|glpat-|ghp_|ghs_' \
		--exclude-dir=.git --exclude-dir=node_modules . || echo "clean"
