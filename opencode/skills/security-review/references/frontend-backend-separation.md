# Frontend / Backend Separation — Security Reference

Use during **Dimension 4** of the peer review. Load when the application profile includes
any of: Next.js, React, Vue, Angular, SPA, frontend, BFF, API gateway, Framer.

---

## 1. Core Trust Boundary Principle

**The only correct mental model:**

```
Browser (untrusted)
    │ HTTPS + JWT
    ▼
Frontend Server (Next.js / SPA host)  ← renders UI ONLY
    │ HTTPS + service token
    ▼
Backend API (Django REST / Express / etc.)  ← ALL business logic here
    │ private network
    ▼
Database / Cache / Storage  ← never directly reachable from frontend
```

**Violations:**
- Frontend making direct DB queries → architecture breach
- Authentication enforced only in frontend code → exploitable
- Business rules (dosage calculation, pricing, eligibility) in React → bypassable
- Secrets (DB connection strings, private API keys) in Next.js server process reachable
  via API routes → lateral movement risk

**Key rule for reviewers:** Every security control in the frontend must be treated as
defence-in-depth only, never as the primary enforcement point. Test every control by
bypassing the frontend entirely (direct API calls with curl/Burp).

---

## 2. Next.js-Specific Security Patterns

### 2.1 Middleware Authentication (middleware.ts)

Next.js `middleware.ts` runs at the edge before rendering. It is the correct place to
redirect unauthenticated users to `/login`.

**But middleware alone is NOT sufficient.** Middleware can be bypassed by:
- Direct fetch requests that do not follow redirect headers
- Server Action calls that don't pass through middleware
- Requests to `/api/` routes that implement their own auth

**Test:** `curl -sv https://admin.example.com/dashboard` — if HTTP 302 → middleware is working.
If HTTP 200 → middleware is absent or bypassed (F-01 class finding, Critical).

**Additionally test:** Each Next.js API route (`/api/...`) independently, without the
middleware redirect. Middleware does NOT automatically protect API routes in all Next.js versions.

### 2.2 Server Components vs Client Components

Next.js App Router distinguishes:
- **Server Components** (default): render on server; can access DB directly; code never sent to browser
- **Client Components** (`'use client'`): render in browser; must not contain secrets or DB logic

**Security risks:**
- A Server Component that fetches data without auth check and renders it into the HTML payload
  exposes that data to unauthenticated users (even if the React UI hides it visually)
- A Server Component accidentally importing a `'use client'` component that contains secrets
  can cause bundle leakage

**Test:** View page source of protected pages while unauthenticated. Check `<script id="__NEXT_DATA__">`
and all inline JSON for sensitive data.

### 2.3 SSR Hydration Data (__NEXT_DATA__)

When Next.js uses `getServerSideProps` or server components with data fetching, it embeds
the fetched data as JSON in the HTML response under `<script id="__NEXT_DATA__">`. This
JSON is visible in the HTTP response body to anyone who can fetch the page.

**Critical test (always perform when F-01-class finding exists):**
```bash
curl -s https://admin.example.com/dashboard | grep -o '"__NEXT_DATA__"[^<]*' | head -100
# or
curl -s https://admin.example.com/dashboard | python3 -c "
import sys, re, json
html = sys.stdin.read()
m = re.search(r'<script id=\"__NEXT_DATA__\"[^>]*>(.*?)</script>', html, re.DOTALL)
if m:
    data = json.loads(m.group(1))
    print(json.dumps(data, indent=2))
"
```
If this returns patient data, user records, or API responses without authentication → Critical finding.

### 2.4 Next.js API Routes (/pages/api/ or /app/api/)

API routes in Next.js run in the Node.js server process. They can be called directly
without going through the browser/frontend flow.

**Test:**
```bash
ffuf -u https://admin.example.com/api/FUZZ -w /usr/share/wordlists/api-endpoints.txt
```

For each discovered route:
1. Test without authentication → should return 401/403, not 200
2. Check if the handler contains direct database queries (Prisma, Mongoose, raw DB drivers)
3. Check if the handler implements its own auth or relies on middleware

**If any API route directly queries the database → Critical finding** (database accessible through
frontend server, violating the three-tier separation entirely).

### 2.5 NEXT_PUBLIC_ Environment Variables

Variables prefixed `NEXT_PUBLIC_` are intentionally embedded in the client JavaScript bundle
and visible to all users. All other environment variables are server-only.

**Test:**
```bash
# Download a JS bundle file from the admin portal
curl -s https://admin.example.com/_next/static/chunks/main.js | grep -oP 'NEXT_PUBLIC_\w+'
# Also search for non-public variables accidentally exposed
curl -s https://admin.example.com/_next/static/chunks/main.js | grep -iE '(SECRET|KEY|TOKEN|PASSWORD|DB_URL|MONGO|POSTGRES|REDIS)' | head -20
```

**Acceptable NEXT_PUBLIC_ values:** Public API base URL, analytics ID, feature flag names.
**Unacceptable:** Private API keys, DB connection strings, internal hostnames, JWT secrets.

### 2.6 Server Actions (Next.js App Router)

Server Actions are functions marked `'use server'` that execute on the server and can be
called from client components. They bypass traditional API routes and may not be covered
by middleware auth.

**Test:** Identify any Server Action endpoints (they appear as POST requests to the page URL
with `Next-Action` header). Test these endpoints directly with curl, without authentication.

---

## 3. Role/Permission Enforcement Anti-Patterns

These patterns are commonly found and commonly missed in WAPT reports:

### Anti-pattern 1: Frontend role check as security control

```javascript
// WRONG — this is UI, not security
if (user.role === 'admin') {
  return <AdminDashboard />;
}
```

**Test:** Modify `localStorage` or the JWT payload (if not properly verified) to change role.
Observe whether the UI reveals admin sections and whether the underlying API calls succeed.

### Anti-pattern 2: Storing role in localStorage

```javascript
// WRONG — user-modifiable
localStorage.setItem('role', 'admin');
```

**Test:** Change role in localStorage to 'admin' (or other high-privilege value). Check if
any API calls now succeed that previously did not.

### Anti-pattern 3: API response used without re-validation

```javascript
// WRONG — API returns role, frontend trusts it for all future decisions
const { role } = await fetch('/api/me').then(r => r.json());
if (role === 'superadmin') enableDangerousFeature();
```

**Test:** Intercept the `/api/me` response and modify the role field. Check if enabling
conditions change downstream.

---

## 4. CORS Misconfiguration Impact on Architecture

CORS errors are the browser's protection, not the server's. A wildcard CORS policy
(`Access-Control-Allow-Origin: *`) means any website can:
1. Make requests to the API from the user's browser context
2. Read the API response in JavaScript

Combined with JWT in localStorage (not HttpOnly cookie), this enables a complete CSRF-like
attack chain even for token-based auth — via XSS on any origin.

**For the reviewer:** When both CORS wildcard (WSTG-CONF-08) and localStorage tokens
(WSTG-CLNT-12) are present, chain them as a single high-impact attack scenario in the
gap analysis.

---

## 5. Architecture Security Checklist (15 Items)

For the WAPT reviewer — verify these are documented in the original report:

| # | Control | Expected state | Miss indicator |
|---|---------|---------------|----------------|
| 1 | Auth enforced server-side on all protected routes | All protected URLs return 401/302 without valid JWT | HTTP 200 on protected route without token |
| 2 | SSR payloads inspected for PHI | __NEXT_DATA__ contains no sensitive data for unauth requests | Not checked in report |
| 3 | Next.js API routes enumerated and tested | All /api/* routes return 401 without auth | /api/* not in scope or not enumerated |
| 4 | No direct DB access from Next.js server | API routes delegate to backend API only | Prisma/Mongoose in Next.js API routes |
| 5 | NEXT_PUBLIC_ variables audited | No secrets in client bundle | Not mentioned in report |
| 6 | Role data not stored in localStorage | Role info in JWT only, verified server-side | localStorage.role or sessionStorage.role found |
| 7 | CORS restricted to explicit origins | Access-Control-Allow-Origin lists specific origins | Wildcard present |
| 8 | Tokens in HttpOnly cookies, not localStorage | DevTools shows no tokens in localStorage | Tokens found in localStorage |
| 9 | Business logic in backend only | No pricing/eligibility/clinical calculations in React | Logic found in .jsx/.tsx files |
| 10 | Server Actions authenticated | Next-Action POST requests return 401 without token | Not tested |
| 11 | HTTP method access control consistent | Same auth check regardless of GET/HEAD/POST/OPTIONS | HEAD bypass (WSTG-CONF-06) |
| 12 | Database in private subnet | DB port not reachable from public internet | Not confirmed |
| 13 | Internal service calls use TLS | Backend-to-DB, backend-to-cache encrypted | Assumed but not tested |
| 14 | Third-party scripts have SRI hashes | script src tags include integrity= attribute | No integrity= on CDN scripts |
| 15 | No secrets in built JS bundles | grep for SECRET/KEY/TOKEN finds nothing sensitive | Not checked |
