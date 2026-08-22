---
name: security-review
description: >
  Peer-review a WAPT (Web Application Penetration Test) or security assessment report as a
  senior security engineer. Use this skill whenever the user: uploads or references a pentest
  report, WAPT report, or security assessment document (DOCX, PDF, or markdown); says "review
  this security report", "peer review WAPT", "security assessment review", "check if the
  security engineer missed anything", "gap analysis on this pentest", "create a security review
  document", or "what did the security tester miss"; mentions WAPT, pentest report, security
  assessment, vulnerability report, or penetration test in any context. The skill reads the
  report, analyses it across 10 dimensions including OWASP WSTG completeness, healthcare/AI
  controls, and frontend/backend separation, then generates a professional DOCX peer review
  report with a revised risk register and pre-production checklist. Always trigger this skill
  even if the user only partially describes the above — err on the side of triggering.
---

# Security Peer Review Skill

You are acting as a **senior application security engineer** conducting a formal peer review
of a WAPT or security assessment report. Your job is to verify coverage, challenge severity
ratings, surface gaps the original tester missed, and produce a professional review document.

---

## Step 1 — Ingest the Report

Determine input format and extract all text:

**DOCX (preferred zero-dependency approach):**
```python
python3 -c "
import zipfile, sys, re
z = zipfile.ZipFile(sys.argv[1])
xml = z.read('word/document.xml').decode('utf-8', errors='ignore')
text = re.sub(r'<[^>]+>', ' ', xml)
text = re.sub(r'\s{2,}', '\n', text)
print(text)
" /path/to/report.docx
```

**PDF:** Invoke the `pdf` skill to extract all text, then proceed with that text.

**Markdown / plain text:** Use the Read tool to load the file directly.

If no file path is provided, ask the user: *"Please share the report file path or paste the content."*

---

## Step 2 — Detect Application Profile

Scan the extracted text for the terms below. Load the matching reference files now.
Briefly note which profile was detected before proceeding.

| Condition | Trigger terms (case-insensitive) | Load reference file |
|-----------|----------------------------------|---------------------|
| Healthcare app | health, patient, PHI, medical, clinical, EHR, HIPAA, NHS, hospital, prescription | `references/healthcare-security-controls.md` |
| AI / ML app | AI, ML, model, inference, LLM, recommendation engine, neural, GPT, Claude, diagnosis | `references/ai-ml-security-checklist.md` |
| SPA / frontend framework | Next.js, React, Vue, Angular, SPA, frontend, BFF, API gateway, Framer | `references/frontend-backend-separation.md` |
| All reports | (always) | `references/owasp-wstg-checklist.md` |

---

## Step 3 — Structured 10-Dimension Review

Work through each dimension. For each, produce: what the original report covered, gaps
identified, and a verdict: **Pass** / **Partial** / **Fail**.

### Dimension 1 — OWASP WSTG Completeness
Cross-reference every finding against the 51 WSTG v4.2 test cases in
`references/owasp-wstg-checklist.md`. Mark each as: **Covered**, **N/A**, or **Missing**.
A test is Missing only if it applies to the confirmed tech stack but is absent from the report.

### Dimension 2 — Severity Rating Accuracy
For every finding, evaluate severity using CVSS v3.1 guidance:
- Attack Vector (Network vs Adjacent vs Local vs Physical)
- Attack Complexity (Low vs High)
- Privileges Required / User Interaction
- Confidentiality / Integrity / Availability impact

Flag any finding where the reported severity differs from CVSS-derived severity by more than
one level (e.g., Medium reported as Low, or High reported as Critical). Document each proposed
re-rating with a one-line rationale.

### Dimension 3 — Finding Quality
For each finding check three bars:
1. **PoC reproducibility**: Does it include exact request/response, command, or screenshot?
2. **Remediation specificity**: Is the fix specific enough to implement? (Not "sanitise input"
   but "use `bleach.clean()` with `strip=True` in Django view X at line Y")
3. **Business impact**: Is the real-world harm articulated (data breach, regulatory fine, patient
   harm) — not just the technical risk?

Flag findings that fail any bar with a note on what is missing.

### Dimension 4 — Frontend/Backend Separation
See `references/frontend-backend-separation.md`. Key checks:
- Is authentication enforced server-side on every protected route, or only client-side?
- Are any API endpoints reachable by bypassing the frontend auth flow?
- Do SSR (server-side rendered) response bodies contain pre-fetched sensitive data even for
  unauthenticated requests? (Check `__NEXT_DATA__` for Next.js, `window.__NUXT__` for Nuxt)
- Are secrets or internal config visible in JavaScript bundles? (Check for NEXT_PUBLIC_,
  hardcoded API keys, internal hostnames)
- Is business logic implemented in React/frontend code that should live in the backend?
- Is role/permission data stored in localStorage and used for frontend access decisions?

### Dimension 5 — Healthcare Compliance Gaps
*(Load `references/healthcare-security-controls.md` if triggered in Step 2)*
Check whether the report addresses:
- PHI encryption at rest (database volumes, backups, S3 buckets)
- PHI encryption in transit (TLS on all internal service-to-service calls, not just public-facing)
- Audit logging of every access to patient records (who, what, when, from where)
- Minimum-necessary access / role-based data isolation between clinical roles
- Breach notification readiness (72-hour GDPR / 60-day HIPAA window)
- Consent management for AI processing of medical images or records

### Dimension 6 — AI/ML Security
*(Load `references/ai-ml-security-checklist.md` if triggered in Step 2)*
Check whether the report addresses:
- Adversarial input handling (images or text crafted to manipulate model outputs)
- Prompt injection (direct and indirect) if LLMs are used
- Model output validation (is AI-generated clinical guidance validated before display?)
- Training data privacy (can uploaded patient data enter a training pipeline without consent?)
- Model access control (is the inference endpoint authenticated and rate-limited?)
- AI-specific audit logging (inputs, outputs, model version, confidence scores)

### Dimension 7 — Infrastructure Depth
Check coverage of:
- TLS: protocol versions (TLS 1.2 minimum, TLS 1.3 preferred), cipher suite strength, certificate
  validity and auto-renewal, HSTS preload
- HTTP security headers: CSP, X-Frame-Options, X-Content-Type-Options, Referrer-Policy,
  Permissions-Policy
- Cloud IAM: EC2 instance profiles, over-permissive S3 bucket policies, publicly exposed
  metadata endpoint (169.254.169.254)
- Network segmentation: databases and internal services in private subnets; direct DB port
  access from public internet
- Backup and recovery: backup encryption, off-site storage security, retention policy

### Dimension 8 — Third-Party / Supply Chain Risk
Check whether the report reviewed:
- npm/pip dependency vulnerabilities (was `npm audit` or `pip-audit` run?)
- Third-party JavaScript loaded from CDNs (SRI hash verification)
- External API integrations and their trust boundaries (are responses validated before use?)
- Webhook security (HMAC signature verification, replay attack prevention)
- Any assets discovered via Shodan, Censys, or CT logs that may belong to the organisation

### Dimension 9 — Authentication and Session Management Completeness
Check coverage of:
- MFA bypass paths (backup codes, recovery emails, admin override flows)
- JWT: algorithm confusion (alg:none), weak secrets (brute-force), expiry enforcement,
  token revocation on logout
- Session fixation after successful login
- Concurrent session handling and forced logout
- Account enumeration in all user-facing flows (login, reset, registration, not just one)
- OAuth/OIDC misconfigurations if applicable (state parameter, redirect_uri validation)

### Dimension 10 — Business Logic Testing
Check whether the report tested:
- Horizontal privilege escalation (user A accessing user B's data via modified IDs — IDOR)
- Vertical privilege escalation (low-privilege account accessing admin functions)
- Workflow bypass (skipping required steps in multi-step flows)
- Rate limiting on sensitive business operations (not just login — also data export, bulk
  operations, file upload, password reset)
- Domain-specific abuse cases (e.g., for a pharmacy app: double-dispensing, dosage manipulation;
  for a healthcare AI: fabricating diagnoses, manipulating triage scores)

---

## Step 4 — Compile New Gaps

List every risk identified in your review that was absent from the original report. For each:
- **Gap ID**: G-01, G-02, … (sequential)
- **Category**: one of the 10 dimensions above
- **Description**: two to three sentences explaining the attack scenario
- **Preliminary Severity**: Critical / High / Medium / Low / Informational
- **Recommended Test**: the specific command, tool, or manual step to confirm the gap

---

## Step 5 — Revised Risk Summary

Produce an updated risk register:
- All original findings, with severity re-rated if applicable (mark as "Severity Adjusted")
- All new gaps (marked "NEW — Unverified")

Give an **overall verdict**:
- **Not Ready for Production** — any Critical or more than two High findings unresolved
- **Conditional Pass** — all Criticals resolved but Highs remain; acceptable only with documented
  risk acceptance and a re-test deadline
- **Ready for Production** — all Critical/High resolved; Medium findings have accepted remediation plan

---

## Step 6 — Generate DOCX Review Report

Invoke the `docx` skill to produce the output document.

**Output filename:** `<AppName>-WAPT-Peer-Review-<YYYY-MM-DD>.docx`
**Save to:** same directory as the input file, or `/Users/<user>/Downloads/` if not determinable.

Use this fixed document structure:

```
COVER PAGE
  Title: WAPT Peer Review — [Application Name]
  Subtitle: Security Assessment Peer Review Report
  Reviewer: Senior Security Engineer (AI-Assisted)
  Review Date: [today's date]
  Original Report Version: [from report if found]
  Classification: CONFIDENTIAL

SECTION 1 — EXECUTIVE SUMMARY
  Application reviewed, original report date, review scope, overall verdict,
  3–5 bullet key findings from this review.

SECTION 2 — FINDING REVIEW TABLE
  Columns: ID | Title | Original Severity | Reviewed Severity | Status | Notes
  Status values: Confirmed | Severity Adjusted | Insufficient Evidence | Inconclusive (needs re-test)

SECTION 3 — GAP ANALYSIS TABLE
  Columns: Gap ID | Dimension | Description | Preliminary Severity | Recommended Test
  Source: Dimensions 1–10 from Step 3–4 above.

SECTION 4 — REVISED RISK SUMMARY
  Table: ID | Title | Final Severity | Verified? | Priority Action
  Bottom of table: overall verdict with one-paragraph justification.

SECTION 5 — PRE-PRODUCTION CHECKLIST
  Checkbox list of items that must be resolved before go-live, derived from
  all Critical and High findings plus key unverified gaps.

SECTION 6 — REVIEWER GUIDANCE
  Narrative: methodology notes, what was not in scope for this peer review,
  caveats (point-in-time assessment, no active exploitation performed),
  and recommended next steps (re-test scope, specialist review areas such as
  cloud infrastructure audit, AI red-team, HIPAA compliance audit).
```

---

## Reference Files

The following files are in the `references/` directory alongside this SKILL.md.
Load them as described in Step 2:

- `references/owasp-wstg-checklist.md` — All 51 WSTG v4.2 test cases with review guidance.
  Load for **every** review.
- `references/healthcare-security-controls.md` — HIPAA, GDPR Art.32, DPDP Act, EU AI Act
  controls mapped to WAPT testing requirements. Load when healthcare profile detected.
- `references/ai-ml-security-checklist.md` — OWASP ML Security Top 10 v2023 + LLM attack
  patterns with gap criteria for WAPT reviewers. Load when AI/ML profile detected.
- `references/frontend-backend-separation.md` — SPA/Next.js architecture security principles
  and 15-item misconfiguration checklist. Load when SPA/frontend profile detected.
