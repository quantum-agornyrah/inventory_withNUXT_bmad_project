---
title: 'A secretary finds and fixes a member'
type: feature
ticket: '2'
created: '2026-12-10'
status: built
baseline_revision: '17bc2ba625d88fcf8e0f16e722749fc560e88d5d'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** E01-REQ-04, E01-REQ-06, E01-REQ-07, E01-REQ-09, E01-REQ-10, E01-REQ-15, INV-3, INV-5, OKR-1

**Problem:** S1 shipped add-only: the member list is one unfiltered fetch, a saved record can never be corrected, and there is no delete or restore — so the lookup-and-correction journey behind KR-1.1 (find any member by name or phone in under 10s, including filters) is impossible.

**Approach:** Server-side search and filters on the member list API (name/phone query plus section, activity, status), an edit endpoint reusing S1's validation and never touching the number, and soft-delete + restore endpoints over the `deleted_at` column already in the schema; the list page grows a toolbar and the detail page gains edit/delete/restore actions.

## Boundaries & Constraints

**Always:** INV-3 — each member keeps exactly one number from the one series; edit, delete and restore never change or reuse a number, and the series stays gapless with deleted members present. INV-5 — search results and member data are served only to an authenticated secretary. S1's add flow, number assignment, and access gate stay untouched.

**Never:** no hard delete, no audit trail; no PDF export or hosting (1.3); no pagination, sorting, or fuzzy/ranked search; no search over medical fields; no public registration form; no role split.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01-REQ-06 | name search | `q` = case-insensitive part of a name | matching members listed | — |
| E01-REQ-06 | phone search | `q` = digits of member or guardian phone | matching members listed | — |
| E01-REQ-07 | filters | section, activity, and status=deleted, each and combined with `q` | only matching members shown | — |
| E01-REQ-15 | no matches | query matching nothing | empty result + "no members found" message | no error (200) |
| E01-REQ-04 | edit | save changed fields on an existing member | changes persist; number, series and created_at unchanged | field errors → 400 with per-field errors, nothing saved |
| E01-REQ-09 | soft delete | delete an active member | `deleted_at` set; hidden from active list; number kept; next add takes the next unused number | deleting an already-deleted member → 404 |
| E01-REQ-10 | restore | restore a deleted member | back in the active list with its original number | restoring an active member → 404 |
| INV-5 | unauthenticated | any search, edit, delete or restore request | 401; no member data served | 401 |

</frozen-after-approval>

## Code Map

- `server/api/members.get.ts` — active-only list, no params; extend with `q`, `section`, `activity`, `status` (`active` default | `deleted`)
- `server/api/members.post.ts` — lines 24–101 are the body validation block (dates incl. real-calendar check, section/gender/consent/activities) → extract for reuse; the transaction INSERT is S1's add flow — do not change
- `server/api/members/[id].get.ts` — full record, 404s on deleted → also return deleted members with a `deleted` flag (restore UI needs to open them)
- `server/utils/numbers.ts` — `SECTIONS`, `ACTIVITIES`, `formatMembershipNumber` — reuse
- `server/utils/auth.ts` — `requireAuth(event)` — reuse on every new route, unchanged
- `server/db/migrations/0001_init.sql` — `members.deleted_at timestamptz` already exists; no new migration
- `app/pages/index.vue` — member list; grows the search/filter toolbar and E01-REQ-15 empty message
- `app/components/MemberForm.vue` — empty reactive form, emits `submit`, exposes `setServerErrors`/`releaseBusy`; add `initial` + `submitLabel` props for edit pre-fill
- `app/pages/members/new.vue` — POST + per-field-error pattern the edit page mirrors
- `app/pages/members/[id].vue` — detail; gains Edit link, Delete (confirm), Deleted banner + Restore
- `app/assets/main.css` — `.btn`/`.form-error`/`.flag`/`.empty` exist; add toolbar and danger styles
- `scripts/verify-s1.sh` — pattern to follow for `scripts/verify-s2.sh`

## Tasks & Acceptance

**Execution:**
- [x] `server/utils/validation.ts` — extract the validation block from `members.post.ts` as a shared validator (identical rules/errors) — POST and PATCH must validate identically
- [x] `server/api/members.post.ts` — refactor to the shared validator; behavior unchanged
- [x] `server/api/members.get.ts` — `q` (ILIKE name/preferred; digits-contains on both phones), `section`, `activity`, `status` filters — E01-REQ-06/07
- [x] `server/api/members/[id].get.ts` — serve deleted members with `deleted: true`
- [x] `server/api/members/[id].patch.ts` — edit active member: shared validation, update all A–H fields, replace activity links in one transaction; number/created_at untouched — E01-REQ-04
- [x] `server/api/members/[id].delete.ts` — soft delete: set `deleted_at` only where NULL; 404 otherwise — E01-REQ-09
- [x] `server/api/members/[id]/restore.post.ts` — clear `deleted_at` only where set; 404 otherwise — E01-REQ-10
- [x] `app/pages/index.vue` — search box + section/activity/status selects (refresh on change/enter), deleted rows badged, "no members found" when empty — E01-REQ-06/07/15
- [x] `app/components/MemberForm.vue` — `initial` prop seeds the form; `submitLabel` prop
- [x] `app/pages/members/[id]/edit.vue` — fetch record, map to form shape (booleans → yes/no, ISO dates → YYYY-MM-DD), PATCH, mirror new.vue error handling
- [x] `app/pages/members/[id].vue` — action row: Edit link + Delete w/ confirm (active); Deleted banner + Restore (deleted)
- [x] `app/assets/main.css` — toolbar, danger button, deleted badge; keep 360px no-horizontal-scroll (E01-REQ-14 continuity)
- [x] `scripts/verify-s2.sh` — curl+psql checks for every I/O matrix row, unit-test-equivalent

**Acceptance Criteria:**
- OKR-1 (KR-1.1): WHEN a secretary types part of a name or phone, the system shall narrow the list to the matches and one click opens the member with contacts, guardian and activities visible — so a real lookup stays under 10s.
- E01-REQ-14 (continuity): WHEN the list with toolbar or the edit page loads at 360 px, the system shall render without horizontal scrolling.

## Implementation Notes

- 2026-12-10 Built by the step-03 subagent per plan: shared validator extracted verbatim from `members.post.ts` into `server/utils/validation.ts`; list API filters `q`/`section`/`activity`/`status` (all bound params; phone digits normalized); PATCH edit (active-only, `number`/`created_at` never in the UPDATE); DELETE soft-stamp and restore endpoint both conditional UPDATEs with 404 semantics; detail serves deleted members with a flag; list toolbar + no-match message; edit page mirrors new.vue's error handling; deleted members view+restore only. `scripts/verify-s2.sh` = 43 curl+psql checks, idempotent via per-run token.
- Deviation (logged in Plan Change Log): detail moved `app/pages/members/[id].vue` → `[id]/index.vue` — with `[id]/edit.vue` present Nuxt nested the edit route under the detail page (no `<NuxtPage>` outlet) and `/members/:id/edit` rendered the detail; as siblings URLs are unchanged.
- 2026-12-10 Verified after final code state: DB reset to baseline (0 members, next=1); `db:migrate`+`db:seed` rerun clean; `verify-s2.sh` 43/43 PASS; `verify-s1.sh` 23/23 PASS (S1 unchanged); `npx nuxi typecheck` exit 0. Implementer also headless-tested at 360 px (no horizontal scroll on list/detail/edit/new/login). DB reset to clean baseline again after verification; dev server stopped; nothing committed.

## Plan Change Log

- 2026-12-10 (build): detail page moved from `app/pages/members/[id].vue` to
  `app/pages/members/[id]/index.vue` — required. With `[id]/edit.vue` present,
  Nuxt nests the edit route under `[id].vue`, which has no `<NuxtPage>` outlet,
  so `/members/:id/edit` rendered the detail page instead of the form. As
  `[id]/index.vue` the two routes are siblings; URLs are unchanged.
- 2026-12-10 (build): `q` phone matching passes the digit-normalized query to
  Postgres (`regexp_replace(...) ~ $digits::text`); the raw query is used only
  for the name `ILIKE`. Design note honored — digits, with separators dropped.

## Review Triage Log

### Pass 1 — 2026-12-10 — lens: quick — verdicts: high 0 / medium 0 / low 5 / false 0

| # | Finding (location — claim) | Verdict | Route | Evidence |
|---|---|---|---|---|
| 1 | `server/api/members.get.ts:51` — `q` interpolated into `%q%` ILIKE pattern without escaping `%`, `_`, `\` | low | patch | Verified at lines 51/58/63: no escaping, no ESCAPE clause; `?q=a_b` or `?q=%` yields wildcard matches, breaking literal-substring search. Real but only when a typed query contains LIKE metacharacters — rare for name/phone lookups. Direct fix: escape `\`, `%`, `_` in the pattern value (backslash is Postgres ILIKE's default escape char). |
| 2 | `server/api/members.get.ts:52–61` — mixed text+digits `q` phone-matches on the digit fragment alone (e.g. `Amoah 024` matches ~every member) | low | rejected | Verified; but the split is the plan's recorded design (Design Note "digits, with separators dropped" + Plan Change Log entry) and the frozen matrix defines only pure-name or pure-digits queries. A secretary searching name AND phone in one box is not everyday use; choosing mixed-query semantics is a design decision with trade-offs, not a direct correction. Rejected per the low-finding rule. |
| 3 | `app/pages/members/[id]/edit.vue` — all fetch failures render "Member not found." | low | patch | Verified: `useFetch` error is not destructured; `v-if="!m"` shows the 404 wording for any failure, while the sibling `[id]/index.vue` distinguishes 404 vs other errors. Transient 5xx misreports as a missing member (no data served — INV-5 unaffected). Direct fix: mirror the sibling's error branch. |
| 4 | `scripts/verify-s2.sh:342–343` — "deleted member hidden from the active list" check omits the `$CODE = 200` guard every sibling list assertion has | low | patch | Verified in the script: bare `lacks_ids` on a possibly-failed GET; a 500/session-expiry would FAIL the check without indicating cause — weakens the story's own E01-REQ-09 evidence. Direct fix: add the 200 guard. |
| 5 | `app/pages/index.vue:93` — `toolbar-search` class has no CSS rule anywhere | low | patch | Verified by grep: single occurrence, no `.toolbar-search` block in `main.css`; the search field lays out via the generic rules — a dead style hook. Cosmetic. Direct fix: drop the class. |

No intent_gap or bad_plan entries → no loopback; patches dispatched to the step-03 implementer.

Patch actions (same pass): #1 ILIKE metacharacters escaped in the name pattern; #3 edit page distinguishes non-404 fetch errors from 404; #4 200-guard added to the hidden-from-active-list check; #5 dead `toolbar-search` class removed. Post-patch verification 2026-12-10: DB reset to baseline; `db:migrate`+`db:seed` rerun clean; `verify-s2.sh` 43/43 PASS; `verify-s1.sh` 23/23 PASS; `npx nuxi typecheck` exit 0; DB reset to baseline again; dev server stopped.

## Design Notes

- Consolidate, don't repeat: S1's inline validation moves to `server/utils/validation.ts` so PATCH and POST cannot drift apart. POST's response and flow stay identical (verify-s1 must still pass).
- Server-side filtering is the single source of truth. Example filter logic: `(full_name ILIKE $q OR preferred_name ILIKE $q)` OR regexp-match on digit-normalized `q` against `member_phone`/`guardian_phone`; section exact-match; activity via `EXISTS` on `member_activities`; status picks `deleted_at IS NULL` / `IS NOT NULL`.
- Detail page is read-only for deleted members (view + Restore only, no Edit) — restoring first is the only fix path, keeping "deleted means frozen" simple.
- `server/api/numbers/check.get.ts` already counts soft-deleted rows, so the gapless KR-2.2 check holds across deletes — verify, don't change.

## Verification

**Commands:**
- `npm run db:migrate && npm run db:seed` — expected: clean idempotent rerun (no new migration)
- `bash scripts/verify-s2.sh` — expected: all checks PASS
- `bash scripts/verify-s1.sh` — expected: still 23/23 PASS — S1 behavior unchanged
- `npx nuxi typecheck` — expected: exit 0
