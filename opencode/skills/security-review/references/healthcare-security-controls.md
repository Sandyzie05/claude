# Healthcare Security Controls — WAPT Review Reference

Use during **Dimension 5** of the peer review. Load when the application profile includes
any of: health, patient, PHI, medical, clinical, EHR, HIPAA, NHS, hospital, prescription.

For each regulation section, a "What the WAPT must cover" checklist is provided at the end.
Missing checklist items = gaps to report.

---

## 1. HIPAA Security Rule (45 CFR Part 164)

### Administrative Safeguards (§164.308)

| Control | Requirement | WAPT test |
|---------|-------------|-----------|
| Access Control Policy | Formal policy defining who can access what PHI | Verify role-based access enforced per endpoint |
| Workforce Training | Staff trained on PHI handling | Out of scope for WAPT; note in reviewer guidance |
| Security Incident Procedures | Documented detection and response process | Ask whether logging/alerting exists for the WAPT findings |
| Audit Controls | Hardware/software/procedural mechanisms to record activity | Test whether audit logs are generated for PHI access events |

### Physical Safeguards (§164.310)

Primarily out of scope for a web WAPT. Note that cloud-hosted PHI (AWS EC2, RDS) inherits
AWS physical controls under the shared responsibility model. Document AWS region (eu-north-1
in this case) and confirm AWS's HIPAA Business Associate Agreement (BAA) is in place.

### Technical Safeguards (§164.312)

| Control | Requirement | WAPT test |
|---------|-------------|-----------|
| Access Control (§164.312(a)(1)) | Unique user IDs; emergency access; automatic logoff; encryption | Verify per-user accounts; test session timeout; test MFA |
| Audit Controls (§164.312(b)) | Record and examine system activity | Attempt PHI access and verify log entry generated |
| Integrity (§164.312(c)) | PHI not improperly altered or destroyed | Test for IDOR, mass assignment, direct DB write paths |
| Transmission Security (§164.312(e)) | Encrypt PHI in transit | Verify TLS on ALL service-to-service calls, not just public HTTPS |
| Automatic Logoff | Terminate sessions after inactivity | 15-minute idle timeout for admin portals handling PHI |

### What the WAPT Must Cover for HIPAA Compliance

- [ ] Session timeout ≤15 minutes idle (not just token expiry claim — actual server-side invalidation)
- [ ] Every PHI access generates an audit log entry (user, timestamp, resource ID, action)
- [ ] Audit logs are stored separately from application logs and are tamper-evident
- [ ] Encryption at rest confirmed for: database volumes, S3 buckets, backup media
- [ ] TLS enforced on internal service-to-service calls (not just public-facing endpoints)
- [ ] Role-based access prevents cross-patient data access (IDOR testing with multiple test accounts)
- [ ] AWS BAA confirmed (documentation, not a WAPT finding — note as gap if unknown)
- [ ] Minimum-necessary access: pharmacist cannot access dermatology records and vice versa
- [ ] Emergency access procedure tested (if applicable)
- [ ] PHI not present in application logs, error messages, or debug output

---

## 2. GDPR Article 32 — Security of Processing

Applies to: any application processing personal data of EU residents, regardless of where
the company is headquartered. Also applies to EU AI Act for high-risk AI systems.

| Article | Requirement | WAPT relevance |
|---------|-------------|----------------|
| Art. 32(1)(a) | Pseudonymisation and encryption of personal data | Test: is PII/PHI encrypted at rest and in transit? |
| Art. 32(1)(b) | Confidentiality, integrity, availability, resilience | Covered by standard WAPT; also check for DoS vectors on critical paths |
| Art. 32(1)(c) | Ability to restore availability after incident | Backup/recovery testing; out of WAPT scope but note as gap |
| Art. 32(1)(d) | Regular testing of security measures | This WAPT is the evidence; ask if penetration testing is scheduled regularly |
| Art. 25 — Privacy by Design | Data minimisation; access only when necessary | Test: does every API response return only the minimum required fields? |

### GDPR Breach Notification (Art. 33/34)

- **72-hour window**: from discovery to supervisory authority notification
- **High risk**: direct notification to affected individuals
- WAPT should test whether the application has logging sufficient to detect a breach and
  reconstruct what data was accessed (audit log coverage)

### What the WAPT Must Cover for GDPR

- [ ] Personal data not returned in responses where not needed (data minimisation)
- [ ] No PII/PHI in URL parameters (logged by proxies, web servers, CDNs)
- [ ] No PII/PHI in error messages or stack traces
- [ ] Consent mechanism tested — can a user withdraw consent, and is their data deleted?
- [ ] Right to erasure: test whether a deleted account's data is actually removed
- [ ] Data subject access request path: confirm user can request their own data
- [ ] Audit log provides sufficient detail to reconstruct a breach scope

---

## 3. India Digital Personal Data Protection Act (DPDP Act 2023)

Applies to: processing of digital personal data of individuals in India. Relevant to SkinMed AI
given the company's context.

| Section | Requirement | WAPT relevance |
|---------|-------------|----------------|
| § 4 — Lawful Processing | Personal data processed only with consent or legitimate use | Test: is consent captured before processing? Can it be revoked? |
| § 6 — Consent | Explicit, specific, informed, unconditional consent required | UI testing: confirm consent is not pre-ticked; is it granular? |
| § 8 — Data Fiduciary Obligations | Security safeguards; breach notification within 72 hours | Same as GDPR Art. 32; test audit log coverage |
| § 9 — Special categories (children) | Enhanced protections for children's data | If applicable: age verification tested |
| § 11 — Right to information | User can request what data is held | Test data access request flow |
| § 12 — Right to correction | User can correct inaccurate data | Test correction flow for security issues (IDOR, mass assignment) |
| § 13 — Right to erasure | User can request deletion | Test deletion completeness (DB + backups + logs?) |

### Sensitive Personal Data under DPDP

Health data is explicitly listed as sensitive personal data under the DPDP Act. Processing
requires explicit consent. Any WAPT of a health application in India must confirm:
- Consent is captured before AI processing of health images
- Consent records are stored and auditable
- Withdrawal of consent stops further AI processing

---

## 4. EU Artificial Intelligence Act — High-Risk AI Systems (Annex III)

Applies to: AI systems used in healthcare (medical devices, clinical decision support).
SkinMed AI's skin diagnosis/recommendation feature likely qualifies as a high-risk AI system
under Annex III, Category 5 (AI in health and safety).

| Article | Requirement | WAPT/Security relevance |
|---------|-------------|------------------------|
| Art. 9 — Risk Management | Ongoing risk identification and mitigation for the AI system | AI adversarial testing required |
| Art. 10 — Data Governance | Training data quality, bias testing, data provenance | Training data privacy testing (consent, de-identification) |
| Art. 12 — Logging | Automatic logging of AI system operation for traceability | AI inference audit logs: inputs, outputs, model version, timestamp |
| Art. 13 — Transparency | Users informed they are interacting with AI; explainability | Not a WAPT test but note if AI outputs have no disclaimers |
| Art. 14 — Human Oversight | Mechanism for humans to override AI decisions | Test: can a clinician override an AI diagnosis? Is this logged? |
| Art. 15 — Accuracy, Robustness | System performs consistently; adversarial resilience | Adversarial input testing for the AI model |

### What the WAPT Must Cover for EU AI Act Compliance

- [ ] AI inference endpoint is authenticated and rate-limited
- [ ] AI inputs (patient images/text) are logged with patient ID, timestamp, model version
- [ ] AI outputs (diagnosis, confidence score, recommendation) are logged
- [ ] Adversarial input testing performed on the AI endpoint
- [ ] Human override mechanism exists and is access-controlled
- [ ] AI output includes mandatory disclaimer that it is AI-generated (not a substitute for clinical judgment)

---

## 5. Cross-Regulation Summary Checklist

These items are required by at least two of the above regulations:

- [ ] **Audit logging** of all PHI/personal data access (HIPAA + GDPR + DPDP + AI Act)
- [ ] **Encryption at rest** of all personal/health data (HIPAA + GDPR + DPDP)
- [ ] **Encryption in transit** — TLS on all paths, internal and external (HIPAA + GDPR)
- [ ] **Session timeout** ≤15 minutes idle for sessions with PHI access (HIPAA + GDPR)
- [ ] **Role-based access** — minimum necessary data returned per role (HIPAA + GDPR + DPDP)
- [ ] **Breach detection capability** — logging sufficient to reconstruct breach scope (all)
- [ ] **Consent management** — explicit, granular, revocable (GDPR + DPDP + AI Act)
- [ ] **Data subject rights** — access, correction, erasure flows tested (GDPR + DPDP)
- [ ] **AI-specific logging** — inputs, outputs, model version per inference (AI Act + HIPAA)
- [ ] **Adversarial AI testing** — model not manipulable by crafted inputs (AI Act)
