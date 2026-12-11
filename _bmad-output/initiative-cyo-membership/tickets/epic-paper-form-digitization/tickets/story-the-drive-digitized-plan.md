---
title: 'The drive, digitized'
type: feature
ticket: 1
created: '2026-12-11'
status: built
baseline_revision: '60e2b35b48dabbf255fb495e811a4dd301311454'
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

**Traces:** E02-REQ-01, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-10; INV-1, INV-2, INV-3, INV-4, INV-5; OKR-1, OKR-2

**Problem:** The ~15 paper CYO registration forms on the drive have no path into the registry: a secretary cannot attach a photo of a form, enter its fields, and confirm it into a numbered searchable member.

**Approach:** A `digitizations` table holds each uploaded scan plus its pending state (kept out of members entirely, so list/search/export need no new filters). A digitize screen uploads the scan, a review screen reuses `MemberForm.vue` for blank manual entry, and confirming creates the member through E01's numbered registry with the scan linked back.

## Boundaries & Constraints

**Always:** INV-1 (every page/API except login serves only a signed-in secretary), INV-2 (nothing is confirmed until the secretary POSTs confirm from the review screen), INV-3 (one sequential series — confirms take the number through the same `number_series` `FOR UPDATE` transaction as `POST /api/members`), INV-4 (the scan stays linked to the member it produced; member detail shows it), INV-5 (scan bytes served only to an authenticated secretary). E02-REQ-04: the review form covers every registration-form field, sections A–H — reuse `MemberForm.vue` unchanged.

**Never:** no extraction/OCR pre-fill and no correction tracking (ticket 2.2); no online registration, member portal, or notifications; no third-party or external storage for scans (PRD minors'-data risk line — storage stays inside Neon Postgres; the storage contract may move in the pre-2.2 Winston chat); no new dependencies; no changes to `members.get.ts`, `members/export.get.ts`, or numbering rules beyond extracting the shared create.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E02-REQ-01 | Upload happy path | `POST /api/digitizations` multipart JPEG from signed-in secretary | 201 `{id}`; pending row with scan bytes stored | — |
| INV-1 | Unauthenticated upload | POST without session cookie | 401 | Same `requireAuth` guard as all routes |
| E02-REQ-01 | Bad payload | Non-image MIME, or decoded size > 4 MB | Rejected, nothing stored | 400 with field error |
| E02-REQ-03 | Review opens | Open `/digitize/:id` of a pending row | All A–H fields blank for manual entry | — |
| E02-REQ-04 | Correct any field | Review screen | Every MemberForm field editable before confirm | — |
| E02-REQ-05 | Confirm happy path | POST confirm with valid payload | Member created active with next number; 201 `{memberId, number}`; digitization set confirmed, `member_id` linked | — |
| E02-REQ-05 | Invalid fields | POST confirm with missing required fields | 400 `{data.errors}`; member NOT created; digitization stays pending | `setServerErrors` on the form |
| INV-2/INV-3 | Double confirm | Second POST confirm on a confirmed row | 409; no second member, no number burned | `WHERE confirmed_at IS NULL` guard |
| E02-REQ-06 | Pending stays out | Any pending digitization | Absent from `/api/members` list, search, and export | Structural: no members row exists until confirm |
| E02-REQ-07/INV-5 | Scan fetch | `GET /api/digitizations/:id/scan` authenticated vs not | 200 bytes + stored MIME vs 401 | `requireAuth` |
| INV-4 | Scan from member record | Member created by a confirm | Member detail shows "View scan" → the scan | — |
| E02-REQ-08 | Count grows | After a confirm | Reported confirmed count increases by 1 | — |

</frozen-after-approval>

## Code Map

- `server/db/migrations/0001_init.sql` — members columns map 1:1 to form sections A–H; `number_series` single-row table (L98–101); activities + `member_activities` w/ `other_text` (L70–94). Do not change.
- `server/api/members.post.ts` — create: `validateMemberForm` → `sql.begin` → `SELECT next FROM number_series WHERE id=1 FOR UPDATE` (L35–37) → INSERT members (L40–60) → INSERT member_activities (L62–73) → `UPDATE next` (L75). Extract the tx body; keep behavior identical.
- `server/utils/validation.ts:67–179` — `validateMemberForm` returns `{errors, values}` incl. activities + `other_text` rule. Reuse as-is in confirm.
- `server/utils/auth.ts:87–113` — `requireAuth(event)`; every new route calls it first (no server middleware exists).
- `server/utils/db.ts` — `useDb()` postgres.js singleton; `sql.begin` for txs.
- `app/components/MemberForm.vue` — props `initial`/`submitLabel`; emits normalized payload; `setServerErrors`/`releaseBusy` exposed. Reuse unchanged for review.
- `app/pages/members/new.vue` — submit/reuse pattern to copy for the confirm page (L4–28).
- `app/pages/members/[id]/index.vue` — detail cards + actions (L118–140) — add scan section/link.
- `app/pages/index.vue` — toolbar (L124–171) — add "Digitize form" entry; list/search filters untouched.
- `app/assets/main.css` — classes `.card/.toolbar/.btn/.field-*` reused; append only.
- `app/plugins/auth.ts` — auto-guards any new page (path !== '/login').
- `docs/DEPLOYMENT.md` — Vercel Hobby + Neon; serverless (no disk), ~4.5 MB request body cap; Node 22.
- `scripts/verify-s3.sh` — curl smoke pattern (cookie jar, `.env` creds, `PORT` default 3000) to copy.
- `server/api/members/get.ts` + `export.get.ts` — filter only `deleted_at`; do NOT touch (pending exclusion is structural).

## Tasks & Acceptance

**Execution:**
- [x] `server/db/migrations/0002_digitization.sql` -- CREATE `digitizations` (id, scan bytea, scan_mime CHECK jpeg/png/webp, form_data jsonb DEFAULT '{}', member_id NULL REFERENCES members, created_by NULL REFERENCES secretaries, confirmed_at NULL, created_at) -- pending lives outside members (E02-REQ-06).
- [x] `server/utils/registry.ts` -- extract `createMemberInTx(tx, values)` (number FOR UPDATE → INSERT member → INSERT member_activities → bump next) from `members.post.ts` -- one numbering path (INV-3).
- [x] `server/api/members.post.ts` -- call `createMemberInTx`; byte-identical behavior/response -- refactor only.
- [x] `server/api/digitizations.post.ts` -- requireAuth; `readMultipartFormData` with limit; MIME+size checks; INSERT pending row; 201 `{id}` (E02-REQ-01).
- [x] `server/api/digitizations.get.ts` -- requireAuth; return pending list (id, created_at) + confirmed count (E02-REQ-08).
- [x] `server/api/digitizations/[id].get.ts` -- requireAuth; metadata + stored form draft.
- [x] `server/api/digitizations/[id]/scan.get.ts` -- requireAuth; serve bytes + stored MIME (E02-REQ-07, INV-5).
- [x] `server/api/digitizations/[id]/confirm.post.ts` -- requireAuth; `validateMemberForm`; tx: guard `confirmed_at IS NULL` (else 409) → `createMemberInTx` → UPDATE digitization with member_id/confirmed_at/form_data (E02-REQ-02 never; 03–05, INV-2/3/4).
- [x] `server/api/members/[id].get.ts` -- include `digitizationId` when a confirmed digitization references this member -- attach point for INV-4 link.
- [x] `app/pages/digitize/index.vue` -- file picker + client-side canvas downscale (≤2000 px, JPEG ~0.8) + upload → navigate to review; pending list; "N digitized" count; link back to members.
- [x] `app/pages/digitize/[id].vue` -- scan preview (`<img>` from scan URL) + `MemberForm` (blank initial, submitLabel "Confirm digitization") → POST confirm → `navigateTo('/members/'+memberId)`; 400s via `setServerErrors` (E02-REQ-03/04).
- [x] `app/pages/members/[id]/index.vue` -- "View scan" section when `digitizationId` present (new tab to scan URL).
- [x] `app/pages/index.vue` -- toolbar "Digitize form" button → `/digitize`.
- [x] `app/assets/main.css` -- append styles for upload card / scan preview consistent with existing vars.
- [x] `scripts/verify-e02-s1.sh` -- smoke per matrix: unauth 401; upload→pending invisible in list/search/export; confirm→numbered member, count+1, scan served, double-confirm 409 -- proves ACs end-to-end.
- [ ] HITL after deploy: secretary digitizes 5 real drive forms, times each, records against KR-1.2 bands (E02-REQ-10); note results in the ticket.

**Acceptance Criteria:**
- E02-REQ-01: WHEN a secretary uploads a photographed form, the system shall store the scan bytes and create a pending digitization.
- E02-REQ-03: WHILE no extraction exists, the review form shall present every field blank for manual entry.
- E02-REQ-05: WHEN a secretary confirms a review, the system shall create one active member with the next sequential number via the shared registry transaction.
- E02-REQ-06: IF a digitization is unconfirmed, THEN the member list, search, and PDF export shall return no trace of it.
- E02-REQ-07: WHEN an authenticated secretary opens the scan URL or a digitized member's record, the system shall serve the original scan; unauthenticated requests get 401.
- E02-REQ-08: WHEN the digitize page loads, the system shall report the count of confirmed digitizations; the count shall grow by exactly one per confirm.
- OKR-1/KR-1.2: WHEN the live check runs, 5 real drive-form digitizations shall be timed and recorded against the Passable band (<5 min).
- OKR-2/KR-2.1: the confirmed count reaches 15 of the drive's 15 forms within 2 weeks of shipping (tracked outside the code).

## Implementation Notes

## Plan Change Log

## Review Triage Log

Review pass 1 (quick lens, 2026-12-11) — verdicts: high 0, medium 0, low 6 (rejected 4, patched 2), false 1, maybe-false 0.

| # | Finding (location) | Verdict | Route | Evidence |
|---|--------------------|---------|-------|----------|
| 1 | `server/api/digitizations.post.ts` — 4 MB cap applied only after the full body buffers; no transport limit | low | rejected | h3 1.15.11 `readMultipartFormData` takes no size option (`node_modules/h3/dist/index.d.mts:546`); route is `requireAuth`-gated and Vercel's ~4.5 MB transport cap bounds the deployed platform — only a signed-in secretary could balloon a dev server's memory; fix would be a streaming body guard (added complexity). Patched action: none. |
| 2 | `server/api/digitizations.post.ts` — MIME allowlist checks the declared part type, not the bytes | low | rejected | Claim true, but the only uploader is an authenticated secretary and the CHECK + scan route serve only the three image MIMEs — no HTML/JS execution path; magic-byte sniffing is hardening beyond the matrix row ("Non-image MIME"), which is met. |
| 3 | `server/api/digitizations/[id]/confirm.post.ts` — invalid payload against an already-confirmed row returns 400 (validation precedes the state check), not 409 | low | rejected | True, but the review screen renders confirmed rows read-only (`digitize/[id].vue`), so no client sends that combination; no state harm in either ordering (nothing created, no number burned). |
| 4 | OKR-1/KR-1.2 timing has no evidence in this diff | false | rejected | No code defect: the timing run is the ticket's HITL design (`hitl: true`, same pattern as E01's KR-1.1), tracked as the plan's unchecked task and surfaced at handoff. |
| 5 | `app/pages/digitize/index.vue` — canvas downscale exercised by no test | low | rejected | `downscaleToJpeg` is standard canvas code, correct on inspection; the repo has no browser harness and browser click-through is the established manual pattern — the regression scenario is speculative and the fix adds a harness. |
| 6 | `scripts/verify-e02-s1.sh` — unauthenticated `POST /api/digitizations/:id/confirm` never asserted; SSR count assertion greps `digitized`, which matches the static template label | low | patch | Verified at the script; `requireAuth` IS the first statement of `confirm.post.ts`, so the product is correct — test gaps only. Fix: add a 401 assertion and pin the rendered count value. |
| 7 | `app/pages/digitize/index.vue` — pending queue renders the upload id as `#N` with `.member-number` styling, reading like a membership number | low | patch | Verified; the member list uses the formatted `displayNumber`, so `#N` invites quoting confusion on the screen whose point (E02-REQ-06) is that pending uploads are not members. Fix: relabel the id plainly. |

## Design Notes

- **Scan storage = `bytea` in Neon.** Serverless Vercel has no disk; the epic decision keeps S1 in the $0 stack with no third-party storage for minors' data. ~15 phone photos downscale to ~0.5 MB each — trivial for Neon's free tier. The pre-2.2 arch chat may re-home the contract; until then this is it.
- **Client downscale before upload.** Vercel caps request bodies at ~4.5 MB. `digitize/index.vue` resizes via canvas (max side 2000 px, JPEG 0.8) before the multipart POST; server re-checks decoded size ≤ 4 MB as the trust boundary.
- **Draft fields persisted only at confirm** (into `form_data` jsonb for the record). No autosave UI — nothing in the story requires resuming a half-typed review, and 2.2 pre-fill will own drafts.
- **Consolidate, don't repeat:** the codebase already shares `validateMemberForm` between POST/PATCH; `createMemberInTx` continues that pattern so confirm cannot drift from the registry path (INV-3).
- Confirmed count = rows with `confirmed_at IS NOT NULL` (the app's only batch). No "of 15" constant stored; KR-2.1 compares app count vs drive count externally.

## Verification

**Commands:**
- `npm run db:migrate` -- expected: `0002_digitization.sql` applied.
- `npm run typecheck` -- expected: no errors.
- `bash scripts/verify-e02-s1.sh` (dev server on `$PORT`, default 3000; needs `.env` with DATABASE_URL, SESSION_SECRET, seeded secretaries) -- expected: all matrix assertions pass: 401s, pending invisible, confirm creates numbered member, count grows, double-confirm 409.

**Manual checks:**
- On the dev site: upload the PRD's `CYO-FORM.jpg`, leave fields blank, see it in the pending list only; fill all A–H, confirm, land on the member detail showing the number and a working "View scan"; the members list/search/export show no trace of pending rows.

## Build Notes (2026-12-11, local implementation)

- Ran `npm run db:migrate` (0002 applied), `npm run typecheck` (clean), and
  `bash scripts/verify-e02-s1.sh` → **37/37 pass**. Regressions on a clean DB:
  verify-s1 23/23, verify-s2 43/43, verify-s3 27/27; a second e02-s1 run after
  them re-passes 37/37 (rerun-safe: the script's EXIT trap removes its rows and
  rewinds the series so the gapless checks stay green).
- Beyond the API matrix the smoke script also asserts SSR renders: digitize
  page queue/count, review screen with blank A–H form + scan `<img>`, and the
  member detail "View scan" link. A manual API probe confirmed the flow with
  the real PRD asset `CYO-FORM.jpg` (371 KB uploaded, confirmed, scan served
  back byte-identical, `form_data` stored as a jsonb object).
- Deviations / notes:
  - h3 1.15 `readMultipartFormData` takes no options in this version, so the
    "limit" is the handler's own trust boundary: MIME allowlist + decoded
    bytes ≤ 4 MB → 400 field error (matches the I/O matrix and the design
    note; Vercel's ~4.5 MB body cap stays the outer transport limit).
  - `form_data` is written with `tx.json({...values})` — pre-stringifying made
    postgres.js store a jsonb *string*; caught by the smoke script.
  - The scan route sends `Cache-Control: private, no-store` (minors' photos
    must not sit in shared caches).
- Not done here: browser click-through of the upload (canvas downscale runs in
  the browser only) and the HITL 5-form timing — both need the secretary /
  deployed site.
