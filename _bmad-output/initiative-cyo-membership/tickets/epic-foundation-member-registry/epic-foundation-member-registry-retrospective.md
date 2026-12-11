---
baseline: c9c504f
head: 4e00fe8
verdict: accepted
worktree: none (verified in-place at 4e00fe8; working tree otherwise dirty with user's E03 files)
date_run: 2026-12-11T02:40:00Z
---

# Epic Retrospective: Foundation — Member Registry (E01)

## Epic summary

**Built:** the member registry end to end across three stories: cookie-session secretary auth (scrypt, HMAC-signed stateless token, Nitro route guard, login + guard plugin), full member CRUD with INV-3 numbering (single-row `number_series` bumped under `FOR UPDATE` in one transaction), soft delete + restore, search (number exact + ILIKE digit-strip, name partial), a shared server-side validation module, the `CYO-NNNN` PDF export (pdfkit, roster page + one A4 record sheet per member), Postgres migration/seed/backup tooling, the DEPLOYMENT.md runbook, and the nightly-backup GitHub Action.

**Scope note:** story 1.3 cut its deploy task and its 5-flow browser-test task at `4e00fe8` (recorded in the story file). Vercel + Neon exist and run; the three data-layer flows were proven by `scripts/verify-s3.sh` (27 checks, HTTP through the API) instead.

**Done-when status:** all four criteria carry evidence (see Behavior verification). Human acceptance recorded in the epic file at `4e00fe8` ("EPIC ACCEPTED … verified by running the application").

**Commits:** S1 `c9c504f..17bc2ba` · S2 `17bc2ba..fb77dfb` · S3 `fb77dfb..4e00fe8` (epic cut + acceptance; 42 files, +2,192/−264)

## Findings

All findings below were **re-verified against source** after the review lenses (adversarial, edge-case-hunter, verification-gap via bmad-review; plus the workflow's duplication and simplification passes) returned them. Two lens claims were examined and **rejected**: "auth middleware runs before the body is parsed" (Nitro's order is opposite; irrelevant in practice) and "verify-s3 injects `x-forwarded-proto`" (it doesn't — see R8 for what it actually does).

Severity: **high** = wrong data or broken recovery; **medium** = wrong behavior in edge paths or unproven risk; **low** = polish, hygiene, or recorded limitation.

### Triage table

| ID | Sev | Finding | Disposition | Sources |
|----|-----|---------|-------------|---------|
| R1 | high | PATCH named endpoint has full-replace semantics: omitted fields are silently nulled | Fix now | edge, adversarial · `17bc2ba..fb77dfb` |
| R2 | high | Runbook restore instructions contradict the backup container version — PG17 client cannot restore the PG18 dump | Fix now | adversarial · drift `9bc2ea3`↔`d8ff690` |
| R3 | high | Seed members' names carry trailing spaces; `view_member` link href unquoted → broken link | Fix now | edge · `c9c504f..17bc2ba` |
| R4 | med | Export failure is silent (`catch {}` assumes 401); blob URL revoked immediately — breaks Safari/Chrome-Android downloads | Fix now | edge, adversarial · `fb77dfb..4e00fe8` |
| R5 | med | Non-numeric phone passes validation → "No usable contact" flag lies | Fix now | adversarial · `17bc2ba..fb77dfb` |
| R6 | med | PDF layout unproven: a wrapping long name adds a page (WinAnsi confirmed); no page-count assertion; row-vs-page count never checked | Fix next | verification-gap · `fb77dfb..4e00fe8` |
| R7 | med | `/api/numbers/check` fragile three ways: phantom "Gaps:" list for numbers past the series; false "out of step" under a concurrent add (READ COMMITTED, two statements); unbounded `generate_series` DoS on a corrupt row | Fix next | edge, adversarial · `fb77dfb..4e00fe8` |
| R8 | med | Cookie policy asserted nowhere: `verify-s3.sh` "secure flag over https" passes without any https transport (no `Set-Cookie` grep exists); maxAge/SameSite unasserted; Lax + 401-guard never run in a browser | Fix next | verification-gap ×3 · `17bc2ba..fb77dfb` |
| R9 | med | Auth hardening cluster: unthrottled login with synchronous scrypt (flood = brute force + event-loop DoS); logout cannot revoke a stolen cookie (stateless token, no `token_valid_after`); `Secure` depends on spoof-prone `x-forwarded-proto` on any non-Vercel host; fixed 12 h cookie with no sliding refresh can wipe a half-filled form | Fix next (one story) | adversarial ×4 · `c9c504f..17bc2ba` |
| R10 | med | Backup workflow: first runs were manual drills (run #3 green by acceptance) — the 02:30 UTC **schedule itself has never fired**, and GitHub silently disables `schedule:` on repos idle 60 days; artifacts = plaintext PII of minors, 90-day retention, no `permissions:` key | Fix next | verification-gap, adversarial · `fb77dfb..4e00fe8` |
| R11 | med | Verify scripts unsafe against production: no Neon guard; s3 snapshot→delete race loses concurrent rows permanently; secretary passwords passed in curl argv; ILIKE metacharacter path untested | Fix next | adversarial ×2, verification-gap · all ranges |
| R12 | low | Validator/schema drift: schema CHECK permits `Christian Soldiers (18+)`, validator rejects it; enums maintained twice | Fix later | S2 review (known) · `17bc2ba..fb77dfb` |
| R13 | low | Cross-epic duplication (confirmed against E2 at `e8e160b`): SECTIONS/ACTIVITIES ×4 server copies; `missingContact` re-typed ×3; export re-states the list SELECT; fetch-unwrap idiom ×5. Note: E2 partially answered this — it extracted `server/utils/registry.ts` (`createMemberInTx`) so numbering cannot drift; the same move is owed to the enums and contact rule | Fix later (fold into E3 S1) | duplication, simplification, adversarial |
| R14 | low | `scripts/lib/env.mjs` lets `.env` override explicit process env (dotenv-precedence inverted); runbook documents a scratch-dir workaround instead of the fix | Fix later | adversarial · `c9c504f..17bc2ba` |
| R15 | low | No actor recorded for create/edit/delete/restore (`requireAuth` returns the secretary; handlers discard) — consent/registry disputes have no evidence. E2 proves the pattern is cheap: `digitizations.created_by` exists | Later — flag to PM | adversarial · all ranges |
| R16 | low | `age` stored static, never cross-validated against `dob`/`section` | Accepted design (form says "age on the day of declaration") — record in ADR-1/2 context | adversarial · `17bc2ba..fb77dfb` |
| R17 | low | Detail page slices raw ISO: registration timestamps render in UTC, not local | Later | edge · `fb77dfb..4e00fe8` |
| R18 | low | Login redirect drops the intended destination (no `?next=`) | Later (pairs with R9) | edge · `c9c504f..17bc2ba` |
| R19 | low | `CYO-NNNN` invariant silently breaks past member 9999 (`padStart` no-op) | Later; note in numbering decision record | adversarial · `c9c504f..17bc2ba` |
| R20 | info | List/export unbounded (no LIMIT, whole PDF buffered) — fine at parish scale, note as known ceiling | Recorded limitation | adversarial · `17bc2ba..fb77dfb` |

### Details for the high and notable-medium items

**R1 — PATCH nulls omitted fields.** `server/api/members/[id].patch.ts` updates all 27 columns from `validateMemberForm` output; the validator accepts any body containing the 3 required fields, so `PATCH {full_name, section, declared_by}` — the exact body the script's own 404 test uses (`verify-s2.sh:219`) — blanks guardian, medical, and consent data while returning 200. Only the UI's habit of always sending the full payload prevents disaster. Fix: fetch the stored row and merge the submitted values over it before UPDATE (or rename to PUT and require the full record). Source: edge + adversarial lenses, re-verified against `17bc2ba..fb77dfb` code.

**R2 — restore docs contradict the backup.** `nightly-backup.yml` runs `pg_dump` in `postgres:18-alpine` (bumped at `d8ff690` because client 17 refused the PG18 server), but `docs/DEPLOYMENT.md` §4 still describes `postgres:17-alpine` and §5 tells the operator to restore "with the Postgres 17 client tools" — `pg_restore` 17 cannot read a PG18 custom-format dump. The documented disaster path fails at the moment of disaster. Fix: update both sections to "client ≥ server major (18)" and add a cross-check line. Source: adversarial lens, re-verified (`DEPLOYMENT.md:106,123` vs `nightly-backup.yml:33`).

**R4 — silent export failure + revoked blob.** `index.vue:94-95` swallows every export error assuming the guard already redirected (true only for 401); `URL.revokeObjectURL(url)` runs immediately after `a.click()`, which cancels the download in browsers that fetch the blob asynchronously (Chrome Android, Safari iOS). Fix: show a failure message for non-401 errors; revoke after a timeout. Source: edge + adversarial, re-verified.

**R7 — the acceptance-audit endpoint can misreport.** `numbers/check.get.ts` runs two statements in a plain `BEGIN` (READ COMMITTED: per-statement snapshots), so a committed add between them flips `next === max+1` spuriously — the KR-2.2 "zero reused or missing numbers" evidence is recorded from a racy read. The `generate_series(1,max)` gap list is unbounded (a corrupt `number` hangs the request) and lists post-series numbers as "Gaps" (reproduced live: member 11 with `next=11` → "Gaps: 11"). Fix: one transaction with `FOR SHARE` on the series row (matching the writer's lock), clamp max, filter gaps to `< next`. Source: edge + adversarial, re-verified.

**R9 — auth hardening cluster.** All four items share one surface (`server/utils/auth.ts`, `login.post.ts`): (a) no throttling + synchronous scrypt means a cheap flood both brute-forces the two secretary passwords — the entire security boundary for children's medical data — and head-of-line-blocks the instance; (b) logout only clears the browser cookie: a captured token is valid until `exp` with no revocation path short of rotating `SESSION_SECRET` (fix: `token_valid_after` on `secretaries`, ~10 lines); (c) `secure: isHttps(event)` trusts `x-forwarded-proto` — safe on Vercel (overwritten), silently insecure on any future host; (d) fixed 12 h expiry with no slide can expire mid-form and the 401 guard's redirect destroys unsaved work. Recommend one follow-up story plus an ADR section (see Decision records). Source: adversarial lens ×4, re-verified.

**R10 — backup pipeline proven only by drill, not by schedule.** Manual `Run workflow` drills reached run #3 green by acceptance (evidence recorded at `4e00fe8`; the earlier "never run" warning in the plan notes predates both the drill and the `postgres:18-alpine` bump). The nightly 02:30 UTC **schedule** has still never fired — and GitHub silently disables `schedule:` triggers on repos idle 60 days, with no failure signal for a never-run schedule. Artifacts hold the plaintext medical registry for 90 days and the workflow sets no `permissions:`. Remaining fix: let one scheduled run land (or add a freshness alarm now rather than trusting the calendar), add `permissions: contents: read`, and rehearse the *restore* side once (which is exactly where R2's version error bites). Encryption decision → ADR-3. Source: verification-gap + adversarial, re-verified against the acceptance-note evidence.

**R11 — verify scripts can hurt a real database.** None of the three scripts refuse a `.env` pointing at production Neon; `verify-s3.sh` snapshots ids then deletes all active rows — rows created between the snapshot and the UPDATE are never restored by the EXIT trap; login bodies pass passwords as curl argv (visible in `ps`); the ILIKE metacharacter escape (shipped `17bc2ba..fb77dfb`) has no test. Fix: Neon guard clause in all three; `UPDATE … RETURNING id` for the s3 wipe; `-d @file` bodies; one `%`-search check. This retro followed the snapshot/restore discipline manually because of this — the fix makes the discipline unnecessary. Source: adversarial ×2 + verification-gap, re-verified.

## Behavior verification

Ran at HEAD `4e00fe8` (dev server + local Postgres 18), after snapshotting the DB (`/tmp/opencode/cyo-pre-retro.dump`):

| Signal | Expected | Observed | Evidence | Result |
|--------|----------|----------|----------|--------|
| verify-s1 (auth+migrations) | all pass | **23/23 PASS** | live run at `4e00fe8` | PASS |
| verify-s2 (registry) | all pass | **43/43 PASS** | live run | PASS |
| verify-s3 (deploy acceptance) | all pass | **27/27 PASS** | live run; includes KR-2.2 statement ("zero reused or missing numbers — series is exactly 1…10") | PASS |
| `npm run typecheck` | exit 0 | exit 0 | live run | PASS |
| Gate: unauthenticated list → login | 302 `/login` | 302 `/login` | live curl probe | PASS |
| Gate: unauthenticated API | 401 | 401 (list, detail, export, create, delete) | live curl probes | PASS |
| KR-1.3 (secretary+member round trip) | flows work | create→edit→soft-delete→restore→reappear proven by s2; PDF export proven by s3 (bytes + filename) | scripts | PASS |
| KR-2.1 (secretary-only views) | public sees none | probes above + export 401 | live + scripts | PASS |
| KR-2.2 (gapless CYO-NNNN) | zero reused/missing | s3 asserts monotonic 1..N, next==max+1, check endpoint ok; retro's own fresh DB reproduced 1..10 with zero gaps | live runs | PASS |
| KR-2.3 (no orphaned data) | soft delete only | s2: active list, detail 410, restore round trip | scripts | PASS |
| Deployed-site flows | 3 flows on URL | not re-probed (no credentials in retro scope) | recorded evidence: epic file note at `4e00fe8` | UNVERIFIED-RECORDED |

Postgres 18 vs the runbook's stated 17: verified relevant — this is exactly the R2 drift, and live restore of the 18-made dump with the 18 client worked (state restored to byte-identical row counts: 2 secretaries, 10 members, next=11).

**Process evidence — the age bug (found and fixed inside this epic's range, at `2b07d26`):** all 93 curl-based checks stayed green while the deployed Save button silently did nothing for any form with Age filled (`v-model` wrote a number into the string-typed field; the `.trim()` guard threw). A real secretary hit it during live registration; headless Chrome reproduced it; fix verified; same session added scroll-to-error. This is R8's browser-assertion gap with a body count — the class the verification-gap lens predicted is the class that actually shipped, was caught by operation rather than by the suite, and remains un-prevented until AI-7 lands.

**Verdict basis:** every Done-when criterion carries evidence; the three flows recorded on the deployed URL were verified by the human at `4e00fe8` and the same flows pass locally here. Machine decision: **accepted**.

## Previous-retro follow-through

No prior retro for this epic (first in the initiative). Follow-through against `deferred-work.md` items this epic created or inherited:

- **Secure cookies behind HTTPS** — CLOSED; closure re-verified here: `secure` is set and asserted by a live login probe (though only SameSite-independent: see R8 for what remains unasserted). Stayed closed: yes.
- **Record dev/build/test commands in AGENTS.md** — still OPEN; nothing in the run touched it. Action AI-9.
- **Verify-all runner, revisit at a third script** — trigger fired: E2 added `verify-e02-s1.sh` (four scripts now) and this retro ran three manually with a hand-rolled snapshot/restore preamble. Action AI-8.
- **UI polish (print styles, loading skeletons)** — still OPEN, untouched.

## Action items

- [ ] **AI-1** R1 PATCH merge-semantics fix + regression check in verify-s2 — owner: Amelia — now
- [ ] **AI-2** R2 DEPLOYMENT.md §4–§5 client-version fix — owner: Amelia — now
- [ ] **AI-3** R3 trim seed names + quote the href in `view_member` — owner: Amelia — now
- [ ] **AI-4** R4 export error message + delayed blob revoke — owner: Amelia — now
- [ ] **AI-5** R5 minimum-phone-digits validation rule — owner: Amelia — now
- [ ] **AI-6** R7 numbers/check hardening (lock order, clamp, gap filter) — owner: Amelia — next
- [ ] **AI-7** R8 cookie-policy assertions (`Set-Cookie` grep incl. maxAge/SameSite), one Playwright smoke of the cookie login→browse→logout flow, ILIKE metacharacter check — owner: Amelia — next
- [ ] **AI-8** Verify-all runner (deferred-work trigger fired): one command running snapshot → migrate → all verify scripts → restore; adopt as the retro/CI entry point — owner: Amelia — next
- [ ] **AI-9** AGENTS.md command recording (carried from deferred-work) — owner: Amelia — next
- [ ] **AI-10** R9 auth-hardening story: login throttle, `token_valid_after` revocation, secure-cookie default, sliding session + `?next=` return (R18); scope with ADR-1 update — owner: Winston+Amelia — next
- [ ] **AI-11** R10 backup ops: confirm one **scheduled** run lands (or ship the freshness alarm instead of trusting the calendar), `permissions:` key, restore rehearsal with the client version R2 fixes; encryption decision feeds ADR-3 — owner: Eagornyrah+Amelia — next
- [ ] **AI-12** R11 verify-script guards: Neon refusal, `RETURNING id` wipe, `-d @file` credentials — owner: Amelia — next
- [ ] **AI-13** R6 PDF layout: page-count assertion + long-name layout check (or accepted-limitation note in the story) — owner: Amelia — next
- [ ] **AI-14** R12+R13 shared `registry.ts` (enums, missingContact, list-SQL helper) + fetch-unwrap idiom — fold into E03 S1 plan while the surface is being touched anyway — owner: Amelia — later
- [ ] **AI-15** R15 actor/audit trail for member mutations — raise with John (PRD governance invariant) — later
- [ ] **AI-16** R14 env-precedence fix, R17 timezone render, R19 numbering cap note — backlog — later

## Decision records

No `docs/decisions/` existed before this retro. Three decisions were actually made mid-build and are load-bearing; **all three ADRs were approved by the user on 2026-12-11 and written**:

1. [`docs/decisions/0001-cookie-session-auth.md`](../../../../docs/decisions/0001-cookie-session-auth.md) — cookie-session auth over JWT; consequences section carries the R9 follow-ups. Source: S1 plan (validation default), `17bc2ba`.
2. [`docs/decisions/0002-single-row-number-series.md`](../../../../docs/decisions/0002-single-row-number-series.md) — INV-3 numbering via `FOR UPDATE` on a single-row series; notes R19 (9999 cap) and the V4 series-rewind prohibition. Source: INV-3 + `0001_init.sql` + `members.post.ts`.
3. [`docs/decisions/0003-free-tier-hosting-and-backups.md`](../../../../docs/decisions/0003-free-tier-hosting-and-backups.md) — Vercel+Neon free tier, nightly `pg_dump`→artifacts, plus the 2026-12-11 amendment (user decision): **photographs excluded from dumps**; guards AI-2/AI-11 recorded as consequences. Source: `fb77dfb`, `9bc2ea3`, `d8ff690`.

## Acceptance

**Verdict: accepted** — all Done-when criteria evidenced (live re-run: 93/93 script checks + typecheck + gate probes), human acceptance on record at `4e00fe8`. Open items are tracked as action items above; none of them contradicts a criterion (the highest-severity ones — R1, R2 — are latent paths, not observed failures).
