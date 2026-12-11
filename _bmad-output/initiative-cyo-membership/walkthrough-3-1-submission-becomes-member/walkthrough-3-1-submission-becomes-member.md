# Review: 20d181d — story 3.1, "A submission becomes a member"

Target: commit `20d181d` on `opencode/build` (18 files, +1,406/−10).
Plan: [the story plan](../tickets/epic-online-registration-approval/tickets/story-a-submission-becomes-a-member-plan.md) · Ticket: [story 3.1](../tickets/epic-online-registration-approval/tickets/story-a-submission-becomes-a-member.md)

Status legend: `[ ]` open · `[x]` accepted by you. Blocks are accepted only when you say so.

---

## - [ ] 1. Intent *(in progress — current block)*

Pasted verbatim from story 3.1's Description (the ticket that covers this commit):

> An applicant or parent fills the A–H registration form on a public page and submits it without logging in; a secretary finds it in a secretaries-only queue, reviews every field, assigns the section, and approves it into one active, numbered member whose record links the original submission forever — rejected submissions stay kept, secretaries-only, and approvable later. A person runs 5 real approvals and records the timings against KR-1.3.

The timing run (E03-REQ-13) is the human post-deploy step — not in this commit.

## - [ ] 2. Broad strokes *(next)*

The commit opens the app's one unauthenticated door, lands every payload in a new table outside `members`, and replays the proven E02 confirm transaction to turn a submission into a numbered member. Entry points, in reading order:

- [server/api/join.post.ts](../../../server/api/join.post.ts) — the only API route without `requireAuth`: guard ladder, then one INSERT.
- [0003_submissions.sql](../../../server/db/migrations/0003_submissions.sql) — the new `submissions` table: immutable payload, status machine, safety indexes.
- [server/api/submissions/[id]/approve.post.ts](../../../server/api/submissions/[id]/approve.post.ts) — the approve transaction: `FOR UPDATE` → `createMemberInTx` → link-back.
- [app/plugins/auth.ts](../../../app/plugins/auth.ts) — the page gate: exactly one line now allowlists `/login` and `/join`.
- [app/pages/submissions/[id].vue](../../../app/pages/submissions/[id].vue) — the review screen: the applicant's payload re-seeds the shared `MemberForm`, section empty, Approve/Reject.

💡 **Draw move available** (~1,400 lines, new state machine + two doors): worth sketching the pending/approved/rejected flow through the two screens and the approve transaction. Say "draw" if you'd like it.

## - [ ] 3. The public door (server)

Guard ladder in fixed order: honeypot → 500-char cap → shared validator → rate limits → INSERT. The validator gains an options bag so `/join` can skip the section rule while approve/add/edit/confirm keep it — one validator, no drift. IP comes from the first `x-forwarded-for` hop, same proxy-trust posture as `x-forwarded-proto` in auth.

- [server/api/join.post.ts](../../../server/api/join.post.ts) — guards, `delete body.section`, limits ≥5/IP/h and ≥100/24h counted from the table itself.
- [server/utils/validation.ts](../../../server/utils/validation.ts) — `requireSection` option; empty section passes only when opted out.

## - [ ] 4. The submissions table

A new table, not the `digitizations` pattern — a submission has no scan. `form_data` is the validator's normalized payload, written once; approve never touches it (the applicant's original is the record, INV-4). Pending/rejected rows have no `members` row to be found by, which is why list/search/export need no filters.

- [0003_submissions.sql](../../../server/db/migrations/0003_submissions.sql) — columns, status CHECK, UNIQUE `(member_id)` partial index, queue and IP-window indexes.

## - [ ] 5. Approve, reject, queue (the secretary API tail)

Approve is the E02 confirm transaction over `submissions`: validate the reviewed body first (so an approved row with a bad body gets 400 before 409), lock the row `FOR UPDATE` *before* `number_series` (same lock order — races serialize, the loser 409s, no number burned), then `createMemberInTx` and write only the four outcome columns. Reject locks the same way and accepts only `pending`. The queue serves three queue columns, capped at 50 per list.

- [approve.post.ts](../../../server/api/submissions/[id]/approve.post.ts) · [reject.post.ts](../../../server/api/submissions/[id]/reject.post.ts) · [submissions.get.ts](../../../server/api/submissions.get.ts) · [[id].get.ts](../../../server/api/submissions/[id].get.ts)

## - [ ] 6. The public `/join` page and `MemberForm` deltas

`MemberForm` gained two props and nothing else: `hide-section` (skips the radios *and* their client check) and `cancel-to` (the public page must not link into the app). The page adds the honeypot input (hidden, `tabindex=-1`) and swaps the form for a "a secretary will review it" receipt on 201 — no notification promises (v1 line).

- [app/pages/join.vue](../../../app/pages/join.vue) · [MemberForm.vue](../../../app/components/MemberForm.vue) — props, gated note, gated section block.

## - [ ] 7. The secretary screens

Queue = the digitize-index shape (pending, rejected, approved count) reachable from a new dashboard link. Review = the E02 pattern: `MemberForm` seeded from `form_data`, section deliberately empty for the secretary; Approve posts the reviewed payload, Reject posts nothing and only shows on pending rows; approved rows show a banner + member link, rejected stay approvable.

- [submissions/index.vue](../../../app/pages/submissions/index.vue) · [submissions/[id].vue](../../../app/pages/submissions/[id].vue) · [index.vue nav link](../../../app/pages/index.vue)

## - [ ] 8. The link-back (INV-4)

The member detail API grows a `submissionId` sibling to `digitizationId`; the detail page shows a "View submission" card (hidden for soft-deleted members, like the scan card) that opens the review screen. Nothing else on the member side changed.

- [server/api/members/[id].get.ts](../../../server/api/members/[id].get.ts) · [members/[id]/index.vue](../../../app/pages/members/[id]/index.vue)

## - [ ] 9. The verification harness

`verify-e03-s1.sh` (52 checks, rerun-safe) covers every automatable matrix row: 401s, honeypot, both 429 caps (rotated `x-forwarded-for` per phase; 100-row DB-seeded global cap), double-approve 409 with "no number burned", reject→approve, consecutive numbers, `form_data` md5-unchanged, structural invisibility in list/search/export. The EXIT trap deletes exactly this run's token-tagged fixtures and rewinds the series.

- [scripts/verify-e03-s1.sh](../../../scripts/verify-e03-s1.sh)

## - [ ] 10. Periphery

- [The plan](../tickets/epic-online-registration-approval/tickets/story-a-submission-becomes-a-member-plan.md) — built, with triage log; quick-lens review: 6 patches applied, 1 finding deferred.
- [deferred-work.md](../deferred-work.md) — new entry: no verify script checks the DB host before destructive cleanup (fifth instance of E02 retro AI-E2-3).
