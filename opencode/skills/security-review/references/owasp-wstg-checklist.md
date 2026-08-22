# OWASP WSTG v4.2 — Full 51-Test Checklist for Peer Review

Use this file during Dimension 1 review. For each test case, mark the original report as:
**Covered** (tested and documented), **N/A** (not applicable to this tech stack), or
**Missing** (applicable but absent from the report).

---

## OTG-INFO — Information Gathering (10 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-INFO-01 | Conduct Search Engine Discovery | Subdomains, leaked docs, cached pages via Google/Shodan/crt.sh | Only checking Google; missing crt.sh/Shodan |
| WSTG-INFO-02 | Fingerprint Web Server | Server version, framework, OS in headers and error pages | Reporting version present but not confirming server_tokens off recommendation |
| WSTG-INFO-03 | Review Webserver Metafiles | robots.txt, sitemap.xml — disallowed paths, sensitive path hints | Not checking sitemap.xml |
| WSTG-INFO-04 | Enumerate Applications on Webserver | All vhosts, ports, services on same IP | Missing vhost enumeration beyond known hosts |
| WSTG-INFO-05 | Review Webpage Content for Information Leakage | Source code comments, hardcoded keys, .env/config 404 check | Not downloading and grepping JS bundles |
| WSTG-INFO-06 | Identify Application Entry Points | All input vectors: forms, headers, cookies, URL params, API endpoints | Not mapping all API endpoints via Burp spider |
| WSTG-INFO-07 | Map Execution Paths Through Application | User journeys that involve privilege changes | Often skipped; matters for business logic |
| WSTG-INFO-08 | Fingerprint Web Application Framework | Framework-specific file paths, error signatures | Not checking /wp-admin, /phpmyadmin, framework defaults |
| WSTG-INFO-09 | Fingerprint Web Application | Version-specific behaviour, known CVEs for the version | Not mapping version to NVD CVEs |
| WSTG-INFO-10 | Map Application Architecture | WAF detection, CDN, load balancer, reverse proxy topology | Missing WAFW00F or equivalent |

---

## OTG-CONFIG — Configuration and Deployment Management (12 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-CONF-01 | Test Network Infrastructure Configuration | Open ports, firewall rules, SSH/RDP exposure | Only scanning common ports; not all 65535 |
| WSTG-CONF-02 | Test Application Platform Configuration | Debug mode, default files, unnecessary services | Not checking /__debug__, /console, /actuator |
| WSTG-CONF-03 | Test File Extension Handling | Server response to .bak, .sql, .config, .log, .json extensions | Missing .DS_Store, Thumbs.db, .swp |
| WSTG-CONF-04 | Review Old Backup and Unreferenced Files | .git, source maps, backup files, Wayback Machine | Not checking Wayback Machine for old content |
| WSTG-CONF-05 | Enumerate Infrastructure and Application Admin Interfaces | /admin, /console, Swagger, phpMyAdmin, management ports | Swagger found but PIN brute-force not attempted |
| WSTG-CONF-06 | Test HTTP Methods | OPTIONS, TRACE, PUT, DELETE responses; method-based access control bypass | Not testing TRACE (XST risk) |
| WSTG-CONF-07 | Test HTTP Strict Transport Security | HSTS presence, max-age, includeSubDomains, preload | Noting absence but not verifying preload eligibility |
| WSTG-CONF-08 | Test RIA Cross Domain Policy | CORS headers, crossdomain.xml, clientaccesspolicy.xml | Only testing one endpoint; not all API paths |
| WSTG-CONF-09 | Test File Permission | Directory listing, .htaccess exposure, /static/ access | Not testing /uploads/, /media/, /static/ paths |
| WSTG-CONF-10 | Test for Subdomain Takeover | Dangling DNS CNAMEs pointing to unclaimed services | Only doing passive discovery; not checking CNAME targets |
| WSTG-CONF-11 | Test Cloud Storage | S3, Azure Blob, GCS buckets — public access, listing | Testing predictable bucket names but not all permutations |
| WSTG-CONF-12 | Test for Content Security Policy | CSP header presence, unsafe-inline/unsafe-eval directives | Noting absence but not evaluating existing CSP quality |

---

## OTG-IDENT — Identity Management (4 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-IDNT-01 | Test Role Definitions | All roles documented; JWT/session role claims tested | Only documenting Admin; missing sub-roles |
| WSTG-IDNT-02 | Test User Registration Process | Self-registration, email verification, disposable emails | Often skipped if no visible /register page |
| WSTG-IDNT-03 | Test Account Provisioning Process | Admin-created accounts, default passwords, welcome email tokens | Not testing admin-side user creation |
| WSTG-IDNT-04 | Testing for Account Enumeration | Login, reset, and registration flows — all must return uniform responses | Testing login and reset but not registration |
| WSTG-IDNT-05 | Testing for Weak or Unenforced Username Policy | Predictable username patterns, username = email | Pattern identified but exploitability not assessed |

---

## OTG-AUTHN — Authentication Testing (10 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-ATHN-01 | Testing for Credentials Transported over an Encrypted Channel | Credentials in POST body over HTTPS; no HTTP fallback | Not verifying internal API calls also use TLS |
| WSTG-ATHN-02 | Testing for Default Credentials | Default admin/admin, admin/password, app-specific defaults | Not testing all discovered admin paths |
| WSTG-ATHN-03 | Testing for Weak Lock Out Mechanism | Lockout after N failures; X-Forwarded-For bypass; CAPTCHA | Testing login only; not reset / 2FA code endpoints |
| WSTG-ATHN-04 | Testing for Bypassing Authentication Schema | Direct URL access, forced browsing, parameter tampering | SSR data in unauthenticated response body not checked |
| WSTG-ATHN-05 | Testing for Vulnerable Remember Password | "Remember me" token entropy, expiry, revocability | Often skipped if "remember me" not visible in UI |
| WSTG-ATHN-06 | Testing for Browser Cache Weaknesses | Cache-Control on auth pages and API responses | Testing presence of header but not verifying no-store |
| WSTG-ATHN-07 | Testing for Weak Password Policy | Minimum length, complexity, history, common passwords | Not testing common password list (password123) |
| WSTG-ATHN-08 | Testing for Weak Security Question/Answer | If present: answer entropy, guessability | Often N/A but not explicitly documented |
| WSTG-ATHN-09 | Testing for Weak Password Change or Reset | Reset token entropy, expiry, single-use, current password required | Not testing concurrent token invalidation |
| WSTG-ATHN-10 | Testing for Weaker Authentication in Alternative Channels | Mobile API, API keys, legacy /v1 endpoints with weaker auth | Not testing all API versions |
| WSTG-ATHN-11 | Testing Multi-Factor Authentication | MFA presence, TOTP validation, bypass via account recovery | MFA absence noted but recovery path bypass not tested |

---

## OTG-AUTHZ — Authorization Testing (4 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-ATHZ-01 | Testing Directory Traversal / File Include | `../`, `....//`, encoded traversal; LFI via include parameters | Only testing common paths; not URL-encoded variants |
| WSTG-ATHZ-02 | Testing for Bypassing Authorization Schema | Low-privilege token on admin endpoints; role parameter in body | Not testing all admin endpoints exhaustively |
| WSTG-ATHZ-03 | Testing for Privilege Escalation | Mass assignment (role:admin in body); JWT claim modification | Not testing all request body parameters |
| WSTG-ATHZ-04 | Testing for Insecure Direct Object References | Modified IDs returning other users' data | Sequential vs UUID IDs; cross-user data access |

---

## OTG-SESS — Session Management Testing (8 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-SESS-01 | Testing for Session Management Schema | Token entropy (Burp Sequencer); predictability | Not testing all session tokens (access + refresh + remember-me) |
| WSTG-SESS-02 | Testing for Cookies Attributes | Secure, HttpOnly, SameSite, Path, Domain scope | SameSite=None without Secure flag |
| WSTG-SESS-03 | Testing for Session Fixation | Session token changes after login | Partial test — forced pre-auth token sometimes missed |
| WSTG-SESS-04 | Testing for Exposed Session Variables | Session tokens in URL params, Referer header, logs | Not checking Referrer leakage via external links |
| WSTG-SESS-05 | Testing for CSRF | CSRF tokens on state-changing requests; SameSite cookie | Often declared N/A for JWT but not justified |
| WSTG-SESS-06 | Testing for Logout Functionality | Token revocation on logout; back-button navigation; tab sync | Not testing cross-device logout |
| WSTG-SESS-07 | Testing Session Timeout | Idle and absolute timeout; token expiry claims | Checking expiry claim but not idle invalidation |
| WSTG-SESS-08 | Testing for Session Puzzling | Same session variable used for different purposes | Rarely tested; relevant for multi-role apps |
| WSTG-SESS-09 | Testing for Session Hijacking | Token theft via XSS, network sniffing in mixed content | localStorage tokens — direct theft vector not modelled |
| WSTG-SESS-10 | Testing JSON Web Tokens | alg:none, weak secret, expired token, claim tampering | Not testing kid header injection or JWK URL injection |

---

## OTG-INPV — Input Validation Testing (selected key tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-INPV-01 | Testing for Reflected XSS | All input vectors; DOM sources; SVG, data: URIs | Not testing file upload filenames, JSON response reflection |
| WSTG-INPV-02 | Testing for Stored XSS | Stored user content rendered elsewhere | Admin-only stored XSS often dismissed |
| WSTG-INPV-05 | Testing for SQL Injection | All DB-connected parameters; error-based, blind, time-based | Not testing all endpoints; only obvious ones |
| WSTG-INPV-06 | Testing for LDAP Injection | LDAP-backed auth systems | Often N/A but should be documented |
| WSTG-INPV-07 | Testing for XML Injection | XML parsers — XXE, XPath injection | REST APIs can still accept XML with Accept: application/xml |
| WSTG-INPV-11 | Testing for Code Injection | eval, exec, os.system patterns; SSTI | SSTI via template strings not always tested |
| WSTG-INPV-12 | Testing for Command Injection | Shell metacharacters in filename, path, system() inputs | Export/report generation endpoints |
| WSTG-INPV-13 | Testing for Format String Injection | printf-style format strings in logging parameters | Rarely tested in web apps |
| WSTG-INPV-17 | Testing for Host Header Injection | X-Forwarded-Host, X-Host manipulation; cache poisoning | Not testing all cache-eligible responses |
| WSTG-INPV-18 | Testing for Server Side Template Injection | {{7*7}}, ${7*7}, #{7*7} in all user-controlled fields | Not testing all input fields systematically |
| WSTG-INPV-19 | Testing for Server Side Request Forgery | Webhook URLs, URL fetch params, import/export with URL | AWS metadata endpoint (169.254.169.254) not tested |

---

## OTG-ERRH — Error Handling (2 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-ERRH-01 | Testing for Improper Error Handling | Stack traces, framework names, DB errors in responses | Framework version in error messages rated too low |
| WSTG-ERRH-02 | Testing for Stack Traces | Full stack traces in 500 responses | Not testing with malformed multipart, oversized payloads |

---

## OTG-CRYPST — Cryptography (4 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-CRYP-01 | Testing for Weak Transport Layer Security | TLS version, cipher suites, certificate validity, HSTS | Not running testssl.sh or equivalent |
| WSTG-CRYP-02 | Testing for Padding Oracle | CBC mode decryption oracle | Often skipped; PadBuster should be run |
| WSTG-CRYP-03 | Testing for Sensitive Information Sent via Unencrypted Channels | Credentials, tokens in HTTP (not HTTPS) | Internal API calls between services |
| WSTG-CRYP-04 | Testing for Weak Encryption | Custom encryption, MD5/SHA1 for passwords, hardcoded IV | Password storage algorithm not confirmed |

---

## OTG-BUSL — Business Logic Testing (9 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-BUSL-01 | Test Business Logic Data Validation | Server-side validation of all business constraints | Client-side-only validation bypassed via Burp |
| WSTG-BUSL-02 | Test Ability to Forge Requests | Replaying captured requests out of sequence | Multi-step workflow bypass |
| WSTG-BUSL-03 | Test Integrity Checks | Modifying price, quantity, discount fields | E-commerce and billing flows |
| WSTG-BUSL-04 | Test for Process Timing | Race conditions on shared resources | Password reset token race |
| WSTG-BUSL-05 | Test Number of Times a Function Can be Used | Token re-use, voucher re-use, single-use link re-use | OTP/reset token re-use after first use |
| WSTG-BUSL-06 | Testing for the Circumvention of Work Flows | Skipping steps in checkout, approval, onboarding flows | Direct URL to step N without completing step N-1 |
| WSTG-BUSL-07 | Test Defenses Against Application Misuse | Abnormal usage patterns, automated scraping detection | Not testing high-volume automated access |
| WSTG-BUSL-08 | Test Upload of Unexpected File Types | Executable files disguised as images/documents | Polyglot files, zip bombs, path traversal in filename |
| WSTG-BUSL-09 | Test Upload of Malicious Files | Malware, webshells, scripts via upload | .php, .aspx, .js uploads with valid image MIME type |

---

## OTG-CLIENT — Client-Side Testing (11 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-CLNT-01 | Testing for DOM-Based XSS | document.write, innerHTML, location.hash as source | React default escaping provides protection but not for dangerouslySetInnerHTML |
| WSTG-CLNT-02 | Testing for JavaScript Execution | eval(), setTimeout(string), Function() | Third-party scripts calling eval |
| WSTG-CLNT-03 | Testing for HTML Injection | Injecting HTML via DOM manipulation | Markdown renderers, rich text editors |
| WSTG-CLNT-04 | Testing for Client Side URL Redirect | Open redirects in ?next=, ?return=, ?url= params | OAuth redirect_uri validation |
| WSTG-CLNT-05 | Testing for CSS Injection | Style injection via user input | Not usually tested; relevant for attribute injection |
| WSTG-CLNT-06 | Testing for Client Side Resource Manipulation | Modifying resource URLs loaded by the page | Prototype pollution |
| WSTG-CLNT-07 | Test Cross Origin Resource Sharing | Preflight responses, Access-Control-Allow-Credentials | Not testing all API paths — only homepage |
| WSTG-CLNT-08 | Testing for Cross Site Flashing | Flash components | N/A for modern apps; document as N/A |
| WSTG-CLNT-09 | Testing for Clickjacking | X-Frame-Options, CSP frame-ancestors | Header present but loading in iframe not confirmed |
| WSTG-CLNT-10 | Testing WebSockets | WebSocket auth, injection via WS messages | WebSocket endpoint not discovered or not tested |
| WSTG-CLNT-11 | Testing Web Messaging | postMessage origin validation | Third-party iframes sending postMessage |
| WSTG-CLNT-12 | Testing Browser Storage | localStorage/sessionStorage for tokens, PII | Finding logged but XSS chain impact not modelled |
| WSTG-CLNT-13 | Testing for Cross Site Script Inclusion | JSONP endpoints, dynamic script src | Legacy API endpoints returning JSONP |

---

## OTG-APISEC — API Testing (2 tests)

| Test ID | Test Name | What to look for in the report | Common miss |
|---------|-----------|-------------------------------|-------------|
| WSTG-APIT-01 | Testing GraphQL | Introspection enabled, batch queries, field-level auth | GraphQL declared N/A but /graphql path not confirmed 404 |
| WSTG-APIT-02 | Testing REST APIs | HTTP method misuse, mass assignment, rate limiting on all endpoints | Rate limiting tested on login only |
