---
title: 'The roster, exported and live'
type: feature
ticket: '3'
created: '2026-12-11'
status: in-progress
baseline_revision: 'fb77dfb2458cd72167886353e6c465e2d8f429f2'
route: full
route_source: auto
risk: medium
review: ''
review_source: ''
lenses_ran: []
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** E01-REQ-13, E01-REQ-18, INV-1, INV-3, OKR-1, OKR-2

**Problem:** The registry is built but lives only on the developer laptop: there is no PDF export of the roster (E01-REQ-13), and no hosted address where both secretaries can work or where the KR-1.1 lookup timings can be taken for real (E01-REQ-18).

**Approach:** A server-side PDF export endpoint (pdfkit) behind the auth gate with an Export PDF button on the list page; deploy to Vercel + Neon free per the OQ-3 decision, making the session cookie `secure` under Vercel's HTTPS; a nightly `pg_dump` GitHub Actions workflow ships backups off-platform; the deployed site is then verified and the 5 real lookups timed.

## Boundaries & Constraints

**Always:** INV-1 — every page and API on the deployed site requires an authenticated secretary. INV-3 — export and deployment never change, consume or reuse a number; the series stays gapless. S1/S2 registry behavior is identical on the deployed site.

**Never:** no analytics or third-party monitoring touching member data (PRD risk line — no Vercel Analytics); no change to registry validation, search or numbering logic; no hard delete; no public registration form (E03); no role split; no Vercel cron jobs — the backup runs in GitHub Actions.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-13 | export populated | authenticated export request, ≥1 active members | PDF download (`application/pdf`): every **active** member with number, name, section, member phone, guardian name and phone; deleted members absent; filename carries the date | — |
| E01-REQ-13 | export empty | authenticated export, zero active members | 200; PDF with title header and a "no members" line | no error |
| INV-1 | unauthenticated export | export request without session | 401; no PDF served | 401 |
| INV-3 | export consumes nothing | series check before and after exports | gapless, `next` unchanged | — |
| INV-1 | hosted secure cookie | sign-in through a proxied HTTPS request (`x-forwarded-proto: https`) | session cookie carries `Secure`; localhost plain-HTTP dev cookie unchanged | — |
| E01-REQ-18 | timed lookups | 5 real lookups by name or phone, incl. section/activity filter, from a phone on the deployed site | each under 10s; timings recorded | any ≥10s recorded as a miss against the KR-1.1 Good band |

## Decisions

- Decision: 2026-12-11 the nightly `pg_dump` backup stores as **GitHub Actions artifacts with 90-day rolling retention** (user chose over Google Drive/rclone and over both); Google Drive remains a possible later addition, not part of this story.

</frozen-after-approval>

## Code Map

- `server/api/members/export.get.ts` (new) — gated PDF endpoint; reuse `requireAuth` (`server/utils/auth.ts`, untouched logic) and the list SELECT shape from `server/api/members.get.ts` (active rows + activity names via `member_activities`)
- `server/utils/auth.ts` — `createSessionCookie` lines 54–59: add `secure` when the request arrives over HTTPS (`x-forwarded-proto` header — deferred-work item); nothing else changes
- `server/utils/db.ts` — line 19 `postgres(url, { max: 10 })` → `{ max: 3, prepare: false }` for Neon's PgBouncer pooler (prepared statements are rejected in transaction mode)
- `app/pages/index.vue` — toolbar actions row (S2): add an `Export PDF` download link; auth gate and filters untouched
- `nuxt.config.ts` — `srcDir`/`serverDir` are load-bearing, keep; do **not** pin `nitro.preset` (Nitro auto-detects Vercel from the platform env, so local `npm run build` stays a node-server build)
- `package.json` — add `pdfkit` + `@types/pdfkit`; scripts unchanged
- `scripts/migrate.mjs` / `scripts/seed.mjs` — unchanged; they run against Neon's **direct** URL from the laptop at setup time
- `.github/workflows/nightly-backup.yml` (new) — daily `pg_dump` (postgres 17-alpine container) → uploaded artifact
- `docs/DEPLOYMENT.md` (new) — Neon + Vercel setup runbook, env contract, backup/restore procedure
- `scripts/verify-s3.sh` (new) — follow `scripts/verify-s2.sh`'s curl+psql pattern
- `.env` / `.env.example` — same variable names; production values arrive at Vercel setup (user-provided; never pasted into chat or committed)

## Tasks & Acceptance

**Execution:**
- [x] `package.json` — add `pdfkit`, `@types/pdfkit`
- [x] `server/api/members/export.get.ts` — `requireAuth` → query active members + activities → render A4 portrait PDF (header: title, generation date, member count; one line per member: number, name, section, member phone, guardian name+relationship+phone; "No members." when empty) → respond `application/pdf` with `Content-Disposition: attachment; filename="cyo-member-list-YYYY-MM-DD.pdf"` — E01-REQ-13
- [x] `app/pages/index.vue` — Export PDF link in the toolbar actions row
- [x] `server/utils/db.ts` — `prepare: false`, `max: 3` — Neon pooler compatibility
- [x] `server/utils/auth.ts` — `secure` on the session cookie when `x-forwarded-proto: https` — deferred-work item lands with the HTTPS deployment
- [x] `scripts/verify-s3.sh` — matrix rows as curl+psql checks: 200+`%PDF` magic+`Content-Disposition` filename; member/guardian names present in the PDF body (inflate streams with python3); empty-list export; 401 unauthenticated; `Secure` cookie via `X-Forwarded-Proto: https` login; `next` unchanged before/after exports; deleted members absent
- [x] `.github/workflows/nightly-backup.yml` — cron daily; `pg_dump "$NEON_DATABASE_URL"` in a postgres:17-alpine job; `actions/upload-artifact` with 90-day retention; document the required repo secret — the OQ-3 mitigation
- [x] `docs/DEPLOYMENT.md` — runbook: create Neon DB → `DATABASE_URL=<direct> npm run db:migrate && npm run db:seed` (fresh DB = demo data stays on the laptop, epic hygiene item satisfied); import repo to Vercel, set the 5 env vars (list them), deploy; smoke checks; restore procedure (`psql` against a downloaded dump); note KR-1.1 timings + KR-2.2 record lines go into the ticket's Notes
- [ ] Deploy (human-in-the-loop, steps in `docs/DEPLOYMENT.md`): user creates Neon + Vercel accounts and pastes values into dashboards/`.env` only; then deployed-site checks: sign-in both secretaries, export opens with real PDF, INV-1 negative test, `/api/numbers/check` gapless, 5 timed lookups from a phone recorded

**Acceptance Criteria:**
- E01-REQ-13: WHEN a secretary requests an export, the system shall produce a PDF of the full member list with contact details (member phone or guardian phone visible).
- E01-REQ-18 (OKR-1): WHEN the live check runs on the deployed site, the secretary shall record 5 real lookup timings by name or phone (including section/activity filter, from a phone) against the KR-1.1 Good band (under 10s).
- OKR-2 (KR-2.2 continuity): WHEN the in-app series check runs against the deployed database, it reports zero reused or missing numbers and a gapless series.
- INV-1: an unauthenticated request on the deployed site is refused — pages redirect to sign-in, APIs return 401.
- Deferred-work continuity: the session cookie carries `Secure` on the HTTPS deployment while localhost dev keeps working over plain HTTP.

## Implementation Notes

## Plan Change Log

## Review Triage Log

## Design Notes

- **pdfkit** (pure JS, standard fonts bundled) — no headless Chrome or native binary, so it survives the Vercel serverless bundle. Golden header: `CYO Membership List — generated 2026-12-11 — 42 members`.
- Neon's **pooled** URL is what the app uses; `prepare: false` is set unconditionally (one code path for local + production; prepared-statement gains are irrelevant at this scale). Migrations/seed use the **direct** URL.
- Secure cookie is derived from the `x-forwarded-proto` header rather than an env flag: Vercel sets it, localhost never sends it — one fewer misconfiguration surface. The header is only trusted behind the platform proxy, which is exactly where it appears.
- Backup = GitHub Actions nightly `pg_dump` → artifact, 90-day retention (frozen Decision). GitHub's scheduled workflow also doubles as the alarm: a failed run emails the repo owner.
- No data wipe code: Neon starts migrated-empty, so the six laptop demo members never reach production.

## Verification

**Commands:**
- `npm run db:migrate && npm run db:seed` — expected: clean idempotent rerun (no new migration)
- `npm run dev` (background) then `bash scripts/verify-s3.sh` — expected: all checks PASS
- `bash scripts/verify-s2.sh` — expected: all PASS (S2 unchanged); `bash scripts/verify-s1.sh` — expected: 23/23 (S1 unchanged)
- `npx nuxi typecheck` — expected: exit 0
- `npm run build` — expected: exit 0 (node-server preset locally; Vercel swaps the preset itself at deploy)

**Manual checks (if no CLI):**
- Open a generated export in a PDF viewer: header + every active member with contacts; the list page's Export PDF button downloads it at 360 px too.
