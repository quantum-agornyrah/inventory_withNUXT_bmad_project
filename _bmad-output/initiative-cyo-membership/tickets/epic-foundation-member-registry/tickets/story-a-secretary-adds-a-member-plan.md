---
title: 'A secretary adds a member'
type: feature
ticket: '1'
created: '2026-12-10'
status: built
baseline_revision: 'c9c504f588ce96748c1fff2de54e43f1424245a5'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-05, E01-REQ-08, E01-REQ-11, E01-REQ-12, E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-19, INV-1, INV-3, INV-5, OKR-2

**Problem:** The repo holds no app yet. This story is the first working end-to-end slice of the registry: a secretary signs in, adds a member with the registration form's fields (sections A–H), and the numbered member appears in the list with a complete detail page.

**Approach:** Greenfield scaffold of the fixed stack (Nuxt 3 + TypeScript, Pinia, Nitro + Postgres): schema and migrations, two seeded secretary accounts, cookie-session auth gating every page and API, member list / add form / detail pages, a gapless CYO-NNNN number series, and an in-app number-series check.

## Boundaries & Constraints

**Always:** INV-1 — every page requires an authenticated secretary (no public form exists until 1.3, so every page is gated); INV-3 — each member gets exactly one number from one sequential series, never reused or reassigned; INV-5 — member record data is served only to an authenticated secretary.

**Never:** no search, filter, edit, delete or restore (1.2); no PDF export or hosting/deployment (1.3); no scans or file storage; no public registration form; no role split (both secretaries full rights); no payments, notifications, analytics on member data.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-11 | sign in | valid secretary credentials | session cookie set, member list opens | — |
| E01-REQ-16 | bad sign-in | unknown user or wrong password | access refused with an error, no member data shown | one generic error; no user enumeration |
| E01-REQ-12 | unauthenticated | any page or API request without a valid session | page redirects to sign-in; API returns 401; no member data served | redirect (pages), 401 (API) |
| E01-REQ-02 | add member | save the full form | record created with the next number; list shows it | form validation errors shown, nothing saved |
| E01-REQ-03 | numbering | save two members in a row | CYO-0001 then CYO-0002 | — |
| E01-REQ-17 | missing contact | saved with neither member phone nor guardian phone | record marked missing a usable contact | — |
| INV-3 | concurrent adds | two saves at the same moment | two distinct consecutive numbers; no gap, no reuse | transaction-level guard |
| E01-REQ-19 | series check | run the in-app check | result recorded: zero reused or missing numbers, gapless CYO-NNNN series | any violation listed in the result |

## Decisions

- Decision: 2026-12-10 secretary auth is a server-side session cookie — two secretaries seeded in Postgres with scrypt-hashed passwords (values from untracked `.env`), an HMAC-signed httpOnly cookie carries the session, pages and APIs are gated server-side, logout clears the cookie (user chose option A over JWT-in-browser-storage).
- Decision: 2026-12-10 the Postgres schema follows the PRD's ER diagram — `members` (one column per form field A–H), `secretaries`, `activities` (fixed set) with a `member_activities` link carrying the free-text "Other" value, single-row `number_series` guarding INV-3, `deleted_at` added now for 1.2 (user chose option A over a flat activities array).

</frozen-after-approval>

## Code Map

- repo root — no app code yet (only BMAD artifacts, AGENTS.md, README); Nuxt 3 TypeScript app is scaffolded here (`npx nuxi init`)
- local Postgres 18 cluster `main` — already online at 127.0.0.1:5432 (Docker daemon is down; do not depend on it); a dedicated database `cyo_membership` is created for this work
- `server/db/migrations/0001_init.sql` — schema: `secretaries(id, name, password_hash)`, `members(id, number int unique, …every A–H field…, photo_consent null/'agree'/'disagree', declared_by, declaration_date, deleted_at null, created_at)`, `activities(name)` fixed set, `member_activities(member_id, activity_id, other_text)`, `number_series(id=1, next int)`
- `server/utils/db.ts` — single pg pool from `DATABASE_URL`; `server/utils/auth.ts` — scrypt verify + HMAC cookie sign/verify + `requireAuth(event)` guard
- `server/api/auth/{login,logout}.post.ts`, `me.get.ts` — E01-REQ-11/16; login sets the cookie, `/me` feeds the auth store
- `server/api/members.get.ts`, `members/[id].get.ts`, `members.post.ts` — list (name, section, number, missing-contact flag), detail (every field incl. guardian, medical, activities, photo consent), create (number series row updated in the same transaction)
- `server/api/numbers/check.get.ts` — duplicates + gap query; returns the recordable KR-2.2 result
- `app/plugins/auth.ts` + `app/stores/auth.ts` (Pinia) — universal gate: redirect unauthenticated page loads to `/login`
- `app/pages/login.vue`, `index.vue` (list + New member), `members/new.vue` (+ `app/components/MemberForm.vue`), `members/[id].vue`
- `scripts/migrate.mjs`, `scripts/seed.mjs` — `npm run db:migrate`, `npm run db:seed` (idempotent; the two secretary name+password pairs come from `.env`)
- `.env` (untracked) + `.env.example` (names only, per repo policy) — `DATABASE_URL`, `SESSION_SECRET`, `SECRETARY_1_NAME/_PASSWORD`, `SECRETARY_2_NAME/_PASSWORD`
- `scripts/verify-s1.sh` — runs the I/O matrix as curl + psql checks against the dev server; idempotent (asserts the next two numbers relative to the current max, so reruns pass)

## Tasks & Acceptance

**Execution:**
- [x] `package.json`, `nuxt.config.ts`, `app/app.vue` — scaffold Nuxt 3 + TS app, add `@pinia/nuxt`, `pinia`, `postgres` — foundation for every later task
- [x] `.env.example`, `.env` — env contract per Code Map; `.env` never committed
- [x] `server/db/migrations/0001_init.sql` + `scripts/migrate.mjs` — schema exactly as Code Map — INV-3 series row and INV-1 secretaries live here
- [x] `scripts/seed.mjs` — idempotently create the two secretaries from `.env` — story note: accounts seeded locally for this story's sign-in
- [x] `server/utils/db.ts`, `server/utils/auth.ts` — pool, scrypt, HMAC cookie, `requireAuth` — shared by all routes
- [x] `server/api/auth/login.post.ts`, `logout.post.ts`, `me.get.ts` — E01-REQ-11/16
- [x] `server/api/members.get.ts`, `members/[id].get.ts` — list + detail, both gated — E01-REQ-05/08
- [x] `server/api/members.post.ts` — transaction: take next number, insert member + activity links — E01-REQ-02/03, INV-3
- [x] `server/api/numbers/check.get.ts` — reuse/gap check — E01-REQ-19
- [x] `app/plugins/auth.ts`, `app/stores/auth.ts` — universal page gate + auth state — INV-1, E01-REQ-12
- [x] `app/pages/login.vue` — sign-in form, error on bad credentials — E01-REQ-11/16
- [x] `app/pages/index.vue` — list with name, section, number, missing-contact flag, New member button — E01-REQ-05
- [x] `app/pages/members/new.vue`, `app/components/MemberForm.vue` — form sections A–H mirroring CYO-FORM.jpg, save → detail — E01-REQ-01/02/17
- [x] `app/pages/members/[id].vue` — every stored field incl. guardian, medical, activities, photo consent, declaration, flag — E01-REQ-08
- [x] `app/assets/main.css` — form-like green header, single-column layout below ~720px, no horizontal scroll — E01-REQ-14
- [x] `scripts/verify-s1.sh` — curl/psql checks for the I/O matrix rows — unit-test-equivalent coverage of the edge cases

**Acceptance Criteria:**
- E01-REQ-01: WHEN a member is saved, the system shall persist every registration-form field (A: full name, Christian/preferred name, DOB, age, gender, section, class/school or occupation, member phone, home address, GhanaPost address; B: guardian name, relationship, phone, alternative phone, email; C: baptized + parish, first communion, confirmation; D: emergency contact name, relationship, phone; E: medical conditions, allergies; F: ticked activities, Other free text, special talent; G: photo consent agree/disagree; H: declaration signature and date), all visible on the detail page.
- E01-REQ-05: WHEN a secretary opens the member list, the system shall show each member's name, section, and membership number.
- E01-REQ-08: WHEN a secretary opens a saved member, the system shall show every stored field including guardian, medical, activities, and photo consent.
- E01-REQ-14: WHEN any page is loaded at phone (360 px) or laptop width, the system shall present it without horizontal scrolling.
- E01-REQ-19 (OKR-2): WHEN the number-series check runs, the system shall report zero reused or missing numbers and a gapless CYO-NNNN series so the secretary can record the KR-2.2 result.
- INV-5: WHEN member record data is requested, the system shall serve it only to an authenticated secretary.

## Implementation Notes

- 2026-12-10 Built the full slice per plan: scaffold (Nuxt 3.21.11, pinned in the lockfile), migration + seed, scrypt/HMAC session-cookie auth, gated members list/detail/create + number-series API, login/list/form/detail pages, responsive CSS, `scripts/verify-s1.sh`.
- **Local Postgres deviation:** the system cluster (`main`, port 5432) is unreachable without sudo, so a user-owned PG 18 cluster was created at `~/.pg/cyo/data` (role `cyo`, port **5433**, db `cyo_membership`); `.env` `DATABASE_URL` points there. After a reboot start it with: `/usr/lib/postgresql/18/bin/pg_ctl -D ~/.pg/cyo/data -o "-p 5433 -c listen_addresses=127.0.0.1 -c unix_socket_directories=/home/eagornyrah/.pg/cyo/sock" -l ~/.pg/cyo/logfile start`. One-line `DATABASE_URL` change moves back to 5432. AGENTS.md's run-commands TODO still needs a `bmad-project-context` refresh to record these.
- **`srcDir: 'app'` + `serverDir: 'server'` in `nuxt.config.ts` are load-bearing:** this machine's Node v22.23.5 has a broken `fs.readdir` Promise API that silently defeats Nuxt 3.21.11's `app/` auto-detection. Do not remove.
- SSR fix: the auth store calls `/api/auth/me` via `useRequestFetch()` so the session cookie is forwarded during SSR; the client wraps `$fetch` once with an `onResponseError` guard (ofetch 1.x has no global defaults/`onError`), login excluded.
- Verified 2026-12-10: `db:migrate`+`db:seed` idempotent rerun clean; `verify-s1.sh` 23/23 PASS twice (script leaves test members by design — reset afterwards with `DELETE FROM member_activities; DELETE FROM members; UPDATE number_series SET next = 1 WHERE id = 1;`); `npx nuxi typecheck` exit 0. DB left at clean baseline (0 members, next=1, 2 secretaries). Nothing committed.
- 2026-12-10 Post-review patches (triage log findings 2,3,4,6,8,9,11) applied by the implementation subagent: real-calendar-date validation (invalid dates → 400 per-field error, series number not consumed), clean date/datetime rendering on the detail page, login-card gutter fix, `gender`/`activities` error spans, fetch-failure states on list + detail, series-check reads wrapped in one transaction, verify-script mktemp fallback. The subagent's `fmtDateTime` sliced the wrong ISO offsets (rendered `2026-12-10 :52`); corrected to `slice(11,16)` (HH:MM) during verification. Post-patch re-verification: invalid dates `2026-02-31`/`2026-13-01`/`2026-04-31` → 400 with next=1 unchanged, leap day `2024-02-29` accepted, detail SSR shows `2024-02-29` / `Date of registration 2026-12-10 16:10` with zero ISO strings in visible markup, `verify-s1.sh` 23/23 PASS, `npx nuxi typecheck` exit 0, migrate+seed rerun clean. Two findings deferred to `_bmad-output/initiative-cyo-membership/deferred-work.md` (cookie `secure` flag → 1.3 hosting; AGENTS.md commands refresh → bmad-project-context). DB reset to clean baseline; dev server stopped.

## Plan Change Log

## Review Triage Log

### Pass 1 — 2026-12-10 — lens: quick — verdicts: high 0 / medium 3 / low 8 / false 1 / maybe-false 0

| # | Finding (location — claim) | Verdict | Route | Evidence |
|---|---|---|---|---|
| 1 | `package-lock.json` — "absent from the change while the plan cites pinned versions" | false | — | The lockfile is part of the change (untracked, in the full diff); it was excluded from the lens-facing diff view only as a generated file. No defect at the cited location. |
| 2 | `server/api/members.post.ts` — impossible calendar dates bypass `DATE_RE` | medium | patch | Verified live 2026-12-10: POST with `dob:"2026-02-31"` returned 201 and Postgres stored **2026-03-03** (silent month rollover — worse than the predicted 500). E02's extraction pre-fill will send exactly such garbage programmatically; stored data would differ from input (E01-REQ-01). |
| 3 | `app/pages/members/[id].vue` — detail renders raw ISO timestamps | medium | patch | Verified live: detail JSON carries `dob:"2016-01-02T00:00:00.000Z"`, `declaration_date` and `created_at` likewise (postgres.js Date → ISO); the page renders them verbatim, so every detail page shows machine format where the form shows clean dates (E01-REQ-08 reading quality). |
| 4 | `app/assets/main.css` — `.login-card` flush against the right viewport edge on phones | low | patch | Math holds: container padding 12 + card `margin: 4vh 12px 0` + `width:100%` puts the card's right border at the viewport edge ≤400 px; asymmetric gap, cosmetic, no scroll. Direct CSS fix. |
| 5 | `/api/numbers/check` has no page calling it (E01-REQ-19) | low | rejected | Real, but the endpoint-only shape is the human-approved plan (Code Map lists the API, no page); the KR-2.2 check is an occasional measurement, not everyday use; a new UI surface is more than a direct correction. Rejected per the low-finding rule. |
| 6 | `MemberForm.vue` — server errors for `gender`/`activities` never rendered | low | patch | Confirmed in the template (no spans for those keys); generic banner still appears. Only reachable via non-browser clients today (form controls emit valid values), but the fix is the direct addition of two error spans. |
| 7 | `server/utils/auth.ts` — session cookie sets no `secure` attribute | medium | defer | Confirmed: httpOnly + lax, never secure. Exposure only exists on the eventual hosted HTTPS deployment, which this story explicitly excludes (Never: hosting/deployment — 1.3/OQ-3); localhost dev needs the cookie over HTTP. Belongs to the hosting story. |
| 8 | `index.vue` / `[id].vue` — fetch failures render as "No members yet." / "Member not found." | low | patch | Confirmed: `useFetch` errors are never inspected; a DB hiccup misreports the registry as empty — misleading for a data-trust app, though no data is lost. Direct fix (render the error). |
| 9 | `numbers/check.get.ts` — reads without a transaction → false "out of step" | low | patch | Confirmed: four separate statements on a pooled connection; a concurrent add between reads flips `gapless` (rare, two users; a rerun settles it). Fix is wrapping the existing reads in one transaction — direct. |
| 10 | `scripts/seed.mjs` — `.env` rename leaves the old secretary valid | low | rejected | Confirmed behavior, but renaming a secretary is a rare admin event and the fix (delete-on-seed of non-env names) adds new destructive behavior to the seed — more than a direct correction. Rejected per the low-finding rule. |
| 11 | `verify-s1.sh` — hard dependency on `/tmp/opencode` for mktemp | low | patch | Confirmed: absent parent → empty `TMP` → cascade of FAILs. `/tmp/opencode` exists in this environment, but the fix is a one-line fallback. |
| 12 | `AGENTS.md` — "No commands exist yet" TODO now stale | low | defer | Real; routed defer per the triage rule that entries whose fix edits agent-context files defer. The managed block belongs to a `bmad-project-context` refresh. |

## Design Notes

- Number display: store `number` as an integer; render `CYO-` + 4-digit zero pad (`CYO-0001`). The series row is updated (`UPDATE number_series SET next = next + 1 … RETURNING`) inside the member-insert transaction, so the series is gapless and un-reusable even under concurrent saves and across future soft deletes.
- Missing usable contact is derived, not stored: `member_phone` and `guardian_phone` both empty ⇒ flag shown on list and detail. No column, so it can never drift after a future edit.
- Passwords: `node:crypto` scrypt with per-user salt; no native hashing dependency.
- Section stored as the form's label string with a CHECK constraint: `Infant Jesus (6–11)`, `Young Apostles (12–17)`, `Christian Soldiers (18+)`.
- Activities fixed set from the form: Choir, Dancing, Quiz, Altar Serving, Bible Study, Marching / Drill, Drama, Sports, Visits to the Sick & Charity; "Other" is a link row carrying free text.
- Form-top "Form No." / "Date of registration" are app-side: the membership number is the form number; registration date is `created_at`.

## Verification

**Commands:**
- `npm run db:migrate && npm run db:seed` — expected: `cyo_membership` schema created, two secretaries present (idempotent rerun clean)
- `npm run dev` (background) then `bash scripts/verify-s1.sh` — expected: every I/O matrix row passes — unauthenticated page/API refused, bad sign-in error, two adds get the next two CYO numbers, missing-contact flag appears, series check clean
- `npx nuxi typecheck` — expected: no type errors

**Manual checks (if no CLI):**
- Open list and a member detail at 360 px and laptop width: no horizontal scroll, every A–H field visible on the detail page.
