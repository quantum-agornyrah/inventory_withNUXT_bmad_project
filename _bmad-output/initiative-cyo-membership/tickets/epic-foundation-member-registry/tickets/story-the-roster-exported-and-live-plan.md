---
title: 'The roster, exported and live'
type: feature
ticket: '3'
created: '2026-12-11'
status: done
baseline_revision: 'fb77dfb2458cd72167886353e6c465e2d8f429f2'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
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
- [x] Deploy (human-in-the-loop, steps in `docs/DEPLOYMENT.md`): user creates Neon + Vercel accounts and pastes values into dashboards/`.env` only; then deployed-site checks: sign-in both secretaries, export opens with real PDF, INV-1 negative test, `/api/numbers/check` gapless, 5 timed lookups from a phone recorded — DONE 2026-12-11: live at https://cyo-membership.vercel.app; all checks passed by the secretary + external probes; KR-1.1 timings 4s/6s/3s/5s/7s (all < 10s Good band); KR-2.2 statement recorded in the ticket Notes.

**Acceptance Criteria:**
- E01-REQ-13: WHEN a secretary requests an export, the system shall produce a PDF of the full member list with contact details (member phone or guardian phone visible).
- E01-REQ-18 (OKR-1): WHEN the live check runs on the deployed site, the secretary shall record 5 real lookup timings by name or phone (including section/activity filter, from a phone) against the KR-1.1 Good band (under 10s).
- OKR-2 (KR-2.2 continuity): WHEN the in-app series check runs against the deployed database, it reports zero reused or missing numbers and a gapless series.
- INV-1: an unauthenticated request on the deployed site is refused — pages redirect to sign-in, APIs return 401.
- Deferred-work continuity: the session cookie carries `Secure` on the HTTPS deployment while localhost dev keeps working over plain HTTP.

## Implementation Notes

- 2026-12-11 Built by the step-03 subagent per plan: `server/api/members/export.get.ts` (pdfkit, gated, read-only, active rows + activity string_agg, golden header, `No members.` empty case, dated attachment filename); Export PDF link in the list toolbar; `secure` cookie via `x-forwarded-proto` (deferred-work item closed); `db.ts` `{ max: 3, prepare: false }` for Neon's PgBouncer; `.github/workflows/nightly-backup.yml` (02:30 UTC, postgres:17-alpine, custom-format dump → artifact, 90-day retention, `workflow_dispatch` for drills); `docs/DEPLOYMENT.md` runbook; `scripts/verify-s3.sh` (27 checks incl. PDF text extraction that inflates streams and decodes pdfkit's hex `TJ` operand).
- Out-of-plan change (logged in Plan Change Log): `app/pages/members/[id]/edit.vue` `id` now `Number(route.params.id)` — Nitro typed routes narrow `` `/api/members/${string}` `` to GET only, and `npx nuxi typecheck` was failing at baseline `fb77dfb` (implementer proved via stash; plan demanded exit 0). Matches the sibling `[id]/index.vue` pattern; PATCH route untouched.
- The implementer committed the work itself as `9bc2ea3` on `opencode/build` (local, unpushed) instead of leaving it dirty for step-05 — squashed workflow otherwise; step-05 will not double-commit.
- 2026-12-11 Verified by the facilitator after final state: DB reset to baseline; `db:migrate`+`db:seed` rerun clean; `verify-s3.sh` **27/27 PASS**; `verify-s2.sh` **43/43**; `verify-s1.sh` **23/23**; `npx nuxi typecheck` exit 0; `npm run build` exit 0 with Nitro preset `node-server` (not pinned). DB reset to baseline again; dev server stopped.
- Matrix audit: all five testable rows covered by passing verify-s3 checks. The E01-REQ-18 row is a timed human measurement on the deployed site — covered by the open Deploy task + `docs/DEPLOYMENT.md §3` checklist, exactly as E01-REQ-19 was in S1.

- 2026-12-11 Post-review patches (triage #2,3,5 doc fixes; #4 guarded export download; #6 continuation line wraps) applied by the step-03 implementer. Facilitator re-verification on the patched tree: DB reset; `verify-s3.sh` 27/27, `verify-s2.sh` 43/43, `verify-s1.sh` 23/23; `npx nuxi typecheck` exit 0; `npm run build` exit 0. Real-browser (headless Chrome + CDP) check of the new client path: export click downloads `cyo-member-list-2026-12-11.pdf` (`%PDF-1.3`, endpoint filename preserved) with no error-page navigation, and a logged-out export click redirects to `/login` through the auth plugin's 401 guard. DB reset to baseline; dev server and Chrome stopped. One carried risk stands: the workflow itself has never run on GitHub (first `Run workflow` drill is in the runbook checklist).
- 2026-12-11 Post-acceptance production bug found by the secretary during live member registration: `v-model` on the Age `type="number"` input wrote a NUMBER into `form.age`, so the `form.age.trim()` guard threw a TypeError — Save silently did nothing whenever Age was filled (Firefox console: `o.age.trim is not a function`). The curl verify suites never typed an age in a browser, so S1/S2/S3 all missed it. Reproduced in headless Chrome, fixed in `MemberForm.vue` (`:value`/`@input` string-preserving binding), verified post-fix (save with age=14 lands on the detail page, `age` column = 14), plus error-visibility improvement (scroll to first `.field-error`; generic banner scrolls into view) on new.vue/edit.vue. verify-s1 23/23, s2 43/43, s3 27/27, typecheck 0. Commit `2b07d26`. Lesson for S2-style browser checks: real-typed form flows need a browser pass, not just curl.
- Remaining open task: **Deploy (human-in-the-loop)** — Neon + Vercel account setup, migrate/seed against the direct URL, env vars, Node 22, Actions secret, then deployed-site smoke checks incl. the 5 KR-1.1 timings from a phone (steps in `docs/DEPLOYMENT.md`). E01-REQ-18/OKR-1 and the deployed-DB halves of OKR-2/INV-1 get their evidence there.

## Plan Change Log

- 2026-12-11 (build): `edit.vue` switched `String(route.params.id)` → `Number(...)` — Nitro typed routes made the PATCH `$fetch` fail `npx nuxi typecheck`, and the plan's Verification requires exit 0. Known-bad state avoided: shipping a story whose typecheck fails. KEEP: the sibling `[id]/index.vue` call pattern is the reference for API calls with dynamic ids.

## Review Triage Log

### Pass 1 — 2026-12-11 — lens: quick — verdicts: high 0 / medium 1 / low 4 / false 2 / maybe-false 0

| # | Finding (location — claim) | Verdict | Route | Evidence |
|---|---|---|---|---|
| 1 | plan Tasks — E01-REQ-18/OKR-2 evidence not produced yet | false | — | The Deploy task is the plan's staged human-in-the-loop step, explicitly left open; story acceptance runs after it, mirroring S1's E01-REQ-19 handling. No code defect or deviation at any cited location — rejected under the plan-file rule. |
| 2 | `docs/DEPLOYMENT.md` — "exactly five variables" lists six names; app reads only 2, `SECRETARY_*` are seed-time only | low | patch | Verified: `SECRETARY_` has zero occurrences under `server/` — only `scripts/seed.mjs` (run from the laptop) reads them. Over-provisioning puts four unusable secret values into Vercel and the count misleads the user at setup. Direct doc fix. |
| 3 | `docs/DEPLOYMENT.md §5` — restore steps self-contradict; following the comment makes `pg_restore` abort; grants can error on a fresh project | medium | patch | Contradiction verified (comment: migrate schema first; prose: pg_restore alone suffices). Reviewer's mechanism partly wrong — ALL `CREATE TABLE`s in `0001_init.sql` are `IF NOT EXISTS` — but the outcome holds: the dump's plain `CREATE TABLE`s collide with a migrated database, so the documented comment-order fails. `--no-owner`-only dumps carry GRANTs to old role names → needs `--no-privileges` on a fresh Neon project. Broken recovery doc for a story whose point is backup safety. |
| 4 | `app/pages/index.vue:129` — expired session + Export link shows raw 401 page, not the sign-in redirect | low | patch | Verified: `app/plugins/auth.ts:24–49` guards only the wrapped `$fetch`/`useFetch`; a plain `<a>` is browser navigation outside it. 12h sessions make stale-tab clicks realistic; no data served (INV-1 holds), wording of the AC only half honored. Direct fix: fetch the PDF through the guarded client (arrayBuffer + object-URL download) so the existing 401 guard redirects. |
| 5 | No Node pinning for Vercel; pdfkit chain needs ≥20.17/20.19 | low | patch | Verified: `package.json` has no `engines`; `package-lock.json` floors `@noble/*` at 20.19. Vercel's current default (22) works, but nothing fixes the runtime version — a stale project setting silently breaks the story's headline feature. Direct doc fix: runbook §2 states to set Node 22. |
| 6 | `server/api/members/export.get.ts` — `lineBreak: false` lets long continuation lines overflow the page silently | low | patch | Geometry verified: second line joins guardian + all activities in one 9 pt run; 3+ activities + a guardian name approaches/exceeds the ~511 pt text width, so activities clip past the page edge. Matrix-critical fields (number, name, section, phones, guardian) lead the lines and survive; the loss is non-required tail — cosmetic-adjacent but real. Direct fix: let the continuation line wrap (verify-s3's extractor concatenates hex chunks in order, so needles survive wrapping). |
| 7 | `server/utils/auth.ts:51–60` — `Secure` derives from a client-influenceable header | false | — | Checked: Vercel's proxy overwrites `x-forwarded-proto` and serverless functions are not directly reachable; the story's frozen deployment is Vercel. The bad outcome requires a topology the intent excludes. Nothing to fix at the cited location for the deployed platform. |

No intent_gap or bad_plan entries → no loopback; patches dispatched to the step-03 implementer.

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
