---
name: ci-debug
description: >
  Debug failing CI/CD pipelines — GitLab CI, GitHub Actions, or similar. Use
  when the user says "CI is failing", "the pipeline is broken", "debug this
  GitHub Actions workflow", or pastes a CI failure log. Identifies root cause
  and provides a fix.
allowed-tools: Read Grep Glob Bash(git:*)
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (CI failure log + .yml config file — bounded)
Forbidden: raw log dump into context beyond 500 lines; returning raw log as output
Sufficiency floor: CI failure log or error message; pipeline config file path
Result format: root cause + concrete fix (file:line reference + code or config change)
Security: external calls: SonarQube API (requires explicit-consent); input trust: user (logs may contain env vars — never return secret values); redact token/key values in output

Debug CI failure: `$ARGUMENTS`

## Diagnostic Process

1. **Read the failure** — look for the first error line (not the downstream cascade). The last few lines of a job log are often just cleanup; the real error is higher up.

2. **Classify the failure type**:

   | Symptom | Likely Cause |
   |---------|-------------|
   | `Cannot find module` | Missing install step, wrong working directory, package not in lockfile |
   | Type / lint errors | Code pushed before local typecheck/lint ran |
   | Test failures | Real regression, flaky test, or environment difference (Node version, env vars) |
   | `Permission denied` | Missing secret, wrong credentials, expired token |
   | `docker: not found` | Runner doesn't have Docker-in-Docker enabled |
   | Timeout | Hung test, infinite loop, or resource contention |
   | `Exit code 137` | OOM killed — runner ran out of memory |

3. **Check environment differences** — compare CI environment vs local:
   - Node/runtime version (`nvm use 22`)
   - Environment variables present in CI but missing locally (or vice versa)
   - File permissions and OS differences (case-sensitive filesystem on Linux)

4. **Read the CI config** (`.gitlab-ci.yml`, `.github/workflows/*.yml`):
   - Is the failing job using the right base image?
   - Is the cache correctly configured (invalidated when lockfile changes)?
   - Are required secrets/variables defined in CI settings?

5. **Propose the fix** — concrete change to either the CI config or the source code.

## Common Fixes
- **Flaky test**: add retry logic or fix the underlying timing assumption
- **Wrong Node version**: add `nvm use 22` or specify `node:22` image
- **Cache miss**: ensure cache key includes `package-lock.json` hash
- **Missing env var**: document it and add to CI secrets

## SonarQube (local checks stay out of the repo)

- **Host / project**: read `sonar-project.properties` (`sonar.host.url`, `sonar.projectKey`). Feature branches are often analyzed as **pull requests**, not branch-only analyses. List PRs: `GET /api/project_pull_requests/list?project=<key>`; issues: `GET /api/issues/search?componentKeys=<key>&pullRequest=<id>&resolved=false` with `curl -u "$SONAR_TOKEN:"`.
- **Fast pre-push equivalent** (developer machine or agent; not committed to repo): `yarn install`, then `yarn lint` and `yarn tsc`. Matches the lightweight part of a typical CI `verify` job.
- **Full Sonar quality gate locally**: use **Node 20+**, export `SONAR_TOKEN`, install [SonarScanner CLI](https://docs.sonarsource.com/sonarqube/latest/analyzing-source-code/scanners/sonarscanner/). Run `yarn test:all --watchAll=false --maxWorkers=2`, then merge LCOV like CI (`for lcov in coverage/*/lcov.info coverage/*/*/lcov.info; do …; done` and `cat coverage/*lcov.info > coverage/lcov.info`), then `sonar-scanner -Dsonar.qualitygate.wait=true` from repo root (same properties as CI's `sonarqube` job).
- **Automation**: prefer CI-side branch analysis or a **personal** `core.hooksPath` pointed outside the clone. Do not add `verify:*` scripts or `.githooks/` to the repository unless the team explicitly wants them versioned.
