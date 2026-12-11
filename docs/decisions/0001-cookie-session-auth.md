# ADR-0001 — Cookie-session auth with a signed stateless token (not JWT, not a session table)

- **Status:** accepted (recorded retroactively at Epic 1 acceptance; ratified 2026-12-11)
- **Date:** decided `17bc2ba` (story 1.1), recorded 2026-12-11
- **Evidence:** `server/utils/auth.ts`, story 1.1 plan (validated default at build), Epic 1 retrospective

## Context

Two parish secretaries are the entire user base; the registry holds children's medical and contact data, so the login boundary is the security boundary. Requests run on Nitro serverless functions, which share no memory: every route needs a cheap, stateless way to verify a session. The alternatives weighed were a JWT library, a server-side session table, and a hand-rolled HMAC-signed token.

## Decision

Sign-in issues an **HttpOnly, SameSite=Lax cookie** holding `secretaryId|issuedAt|expiresAt|HMAC-SHA256(SESSION_SECRET)`. Passwords are scrypt hashes (`scryptSync`, per-user salt). Nitro route middleware calls `requireAuth` on every route except `/api/auth/login`. `Secure` is set when the request arrives over HTTPS (`x-forwarded-proto`). No JWT library, no session table.

## Consequences

- Route guards are dependency-free and serverless-safe; a forged token requires `SESSION_SECRET`, and tampering fails the HMAC check.
- **Accepted costs, tracked as Epic 1 retro findings (AI-10):** logout cannot revoke a token before `exp` (no `token_valid_after`); login has no rate limit while scrypt runs synchronously on the request path; `Secure` depends on a proxy header that is trustworthy only on Vercel; the fixed 12 h expiry has no sliding refresh and can expire mid-form.
- Any host change away from Vercel invalidates the `x-forwarded-proto` assumption — re-check the cookie flags (finding R9) before migrating.
