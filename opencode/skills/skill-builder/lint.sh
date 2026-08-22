#!/usr/bin/env bash
# Data-driven skill linter.
# All patterns live in CONTEXT_RULES.md — this script never needs editing when patterns are added.
# Usage: ./lint.sh <path/to/SKILL.md>
set -euo pipefail

RULES="$(cd "$(dirname "$0")" && pwd)/CONTEXT_RULES.md"
TARGET="${1:?Usage: lint.sh <path/to/SKILL.md>}"
FAIL=0; PASS=0; SKIP=0

if [[ "$(basename "$TARGET")" == "CONTEXT_RULES.md" ]]; then
  echo "Cannot lint CONTEXT_RULES.md against itself"; exit 0
fi

role=$(grep -m1 "^Role:" "$TARGET" 2>/dev/null | awk '{print $2}' || echo "unknown")

# Extract lint records from CONTEXT_RULES.md.
# Output format (tab-separated): KIND | ROLE | SEVERITY | PATTERN | FIX | LABEL
# LINT_FIX must appear before LINT_GREP/LINT_REQUIRE in each block (awk reads forward).
extract_records() {
  awk '
    function val(line,    i) { i = index(line, ": "); return substr(line, i+2) }
    BEGIN { label = prole = sev = fix = desc = "" }
    /^### /           { label = substr($0, 5); prole = "all"; sev = "Major"; fix = desc = "" }
    /^LINT_ROLE:/     { prole = val($0) }
    /^LINT_SEVERITY:/ { sev   = val($0) }
    /^LINT_FIX:/      { fix   = val($0) }
    /^LINT_REQUIRE_DESC:/ { desc = val($0) }
    /^LINT_GREP:/      { printf "GREP\t%s\t%s\t%s\t%s\t%s\n",     prole, sev, val($0), fix,  label }
    /^LINT_SECURITY:/  { printf "SECURITY\t%s\t%s\t%s\t%s\t%s\n", prole, sev, val($0), fix,  label }
    /^LINT_REQUIRE: /  { printf "REQUIRE\t%s\t%s\t%s\t%s\t%s\n",  prole, sev, val($0), desc, label }
  ' "$RULES"
}

while IFS=$'\t' read -r kind prole sev pattern fix label; do
  # Skip role-specific checks that do not apply to the detected role
  if [[ -n "$prole" && "$prole" != "all" && "$prole" != "$role" ]]; then
    SKIP=$((SKIP+1)); continue
  fi

  if [[ "$kind" == "GREP" ]]; then
    # Skip Forbidden: lines — they document what not to do, not what the skill does
    if grep -v "^Forbidden:" "$TARGET" | grep -qE "$pattern" 2>/dev/null; then
      printf "BLOAT    [%-8s] %s\n          Fix: %s\n\n" "$sev" "$label" "$fix"
      FAIL=$((FAIL+1))
    else
      PASS=$((PASS+1))
    fi

  elif [[ "$kind" == "SECURITY" ]]; then
    if grep -qE "$pattern" "$TARGET" 2>/dev/null; then
      printf "SECURITY [%-8s] %s\n          Fix: %s\n\n" "$sev" "$label" "$fix"
      FAIL=$((FAIL+1))
    else
      PASS=$((PASS+1))
    fi

  elif [[ "$kind" == "REQUIRE" ]]; then
    if ! grep -qF "$pattern" "$TARGET" 2>/dev/null; then
      printf "MISSING [%-8s] Required section: \"%s\"\n         %s\n\n" "$sev" "$pattern" "$fix"
      FAIL=$((FAIL+1))
    else
      PASS=$((PASS+1))
    fi
  fi
done < <(extract_records)

printf "Role: %-14s  %d passed / %d failed / %d skipped (role mismatch)\n" \
  "$role" "$PASS" "$FAIL" "$SKIP"
printf "For semantic/security audit: /skill-builder audit %s\n" "$TARGET"

echo ""
if [[ "$FAIL" -eq 0 ]]; then
  echo "PASS"
else
  echo "FAIL"
  exit 1
fi
