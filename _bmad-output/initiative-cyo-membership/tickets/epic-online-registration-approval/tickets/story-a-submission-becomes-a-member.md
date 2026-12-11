---
id: 1
type: story
title: "A submission becomes a member"
parent: epic-online-registration-approval
covers: [E03-REQ-01, E03-REQ-02, E03-REQ-03, E03-REQ-04, E03-REQ-05, E03-REQ-06, E03-REQ-07, E03-REQ-08, E03-REQ-09, E03-REQ-10, E03-REQ-11, E03-REQ-12, E03-REQ-13]
okrs: [OKR-1, OKR-2]
invariants: [INV-1, INV-3, INV-4, INV-5]
context: ["_bmad-output/initiative-cyo-membership/tickets/epic-online-registration-approval/arch-epic-online-registration-approval/arch-epic-online-registration-approval.md", "app/components/MemberForm.vue"]
after: ["epic-foundation-member-registry"]
refined: true
hitl: true
risk: low
---

# A submission becomes a member

## Description

An applicant or parent fills the A–H registration form on a public page and submits it without logging in; a secretary finds it in a secretaries-only queue, reviews every field, assigns the section, and approves it into one active, numbered member whose record links the original submission forever — rejected submissions stay kept, secretaries-only, and approvable later. A person runs 5 real approvals and records the timings against KR-1.3.

## Requirements

- **E03-REQ-01 — Public form:** WHEN a visitor opens the public registration page, the app shall show a form covering registration sections A–H.
- **E03-REQ-02 — Official-use fields withheld:** The app shall not ask the applicant for the "For Official Use Only" number or section.
- **E03-REQ-03 — Anonymous submission accepted:** WHEN a visitor submits the completed form, the app shall store a pending submission with no login.
- **E03-REQ-04 — Submissions secretaries-only:** The app shall serve submission data only to a signed-in secretary.
- **E03-REQ-05 — Review shows every field:** WHEN a secretary opens a submission, the app shall display every submitted field for review.
- **E03-REQ-06 — Approval creates the member:** WHEN a secretary approves a submission, the app shall create an active member through E01's registry with the next number.
- **E03-REQ-07 — Section assigned at approval:** WHEN a secretary approves a submission, the app shall record the section the secretary chose.
- **E03-REQ-08 — One member per submission:** IF a secretary approves an already-approved submission, THEN the app shall create no second member.
- **E03-REQ-09 — Rejection kept, secretaries-only:** WHEN a secretary rejects a submission, the app shall mark it rejected and keep it visible to secretaries only.
- **E03-REQ-10 — Rejected can be approved:** WHEN a secretary approves a rejected submission, the app shall create a member as for a pending submission.
- **E03-REQ-11 — Submission stays linked:** The app shall serve each approved member's original submission, from the member record it produced, only to a signed-in secretary.
- **E03-REQ-12 — Submissions stay out:** IF a submission is not approved, THEN the app shall keep it out of the member list, search, and export.
- **E03-REQ-13 (OKR-1) — KR-1.3 timing run:** WHEN E03's live check runs, the secretary shall record 5 real approval timings against the KR-1.3 bands.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Members-only access — the public registration page is the app's only exception), `INV-3` (Unique sequential numbers), `INV-4` (Source of record), `INV-5` (Sensitive data stays internal)
- Must not change: E01's member add/edit/numbering (only `createMemberInTx` allocates numbers — `AD-2`); E02's digitization flow and `digitizations` table; the member list, search, and export queries (they gain no submission-status filter — `AD-3`, `AD-6`); the login gate for every page except the public form (`AD-5`).
- Intake guards ride `E03-REQ-03`'s path per `AD-8`: shared validation, honeypot, field-length caps, and rate limits — no third-party service touches the public form.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E03-REQ-01, E03-REQ-02 | Open the public registration page without login | Form renders sections A–H; no number or section is asked | Manual in browser |
| E03-REQ-03 | Submit the completed form anonymously | Success receipt; the row appears in the secretary's pending queue | CLI + manual |
| AD-8 guard (E03-REQ-03) | Invalid fields; honeypot filled; 6th submission from one IP in an hour | 400 field errors, nothing stored; 201, nothing stored; 429 | Negative test |
| AD-8 global cap (E03-REQ-03) | 101st submission stored within 24 hours (DB-seeded) | 429; nothing new stored | Negative test, DB-seeded |
| E03-REQ-04, INV-1 | Anonymous request for the queue, a review, or submission data | 401 or sign-in redirect; no data served; the public page still opens | Negative test |
| E03-REQ-05 | Secretary opens a pending submission | Every submitted field shown, values as submitted | Manual |
| E03-REQ-06, E03-REQ-07 | Secretary chooses the section and approves | Active member with the next CYO-NNNN number and the chosen section | Manual + DB check |
| E03-REQ-08 | Approve an already-approved submission twice | 409; no second member; number series shows no burn | Negative test + DB check |
| E03-REQ-09 | Reject a pending submission | Marked rejected; listed to signed-in secretaries only | Manual + negative test |
| E03-REQ-10 | Approve a rejected submission | Member created exactly as from pending: active and numbered | Manual |
| E03-REQ-11 (INV-4) | Open the approved member's record | A "View submission" card opens the original submission payload | Manual |
| E03-REQ-12 | List, search, and export while pending and rejected submissions exist | No unapproved submission appears in any of the three | Negative test |
| E03-REQ-13 (OKR-1) | 5 real approvals on the deployed site | Timings recorded against the Passable band (under 1 minute each) | Human, recorded in Notes |

Verify: From a phone without logging in, submit the form; a secretary approves it in under a minute; the member is numbered, searchable, and its record opens its original submission; a second submission rejected then approved later also becomes a member; list, search, and export show nothing of the unapproved ones.

## References

- parent — _bmad-output/initiative-cyo-membership/tickets/epic-online-registration-approval/epic-online-registration-approval.md, section Requirements
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, section Journeys (UJ-2)
- architecture — _bmad-output/initiative-cyo-membership/tickets/epic-online-registration-approval/arch-epic-online-registration-approval/arch-epic-online-registration-approval.md, sections Story seam contracts, Data schema and migrations, Component and state flows, Invariants and decisions (AD-5..9)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Human steps (hitl): after deploy, the secretaries approve 5 real submissions and record each timing against the KR-1.3 bands (E03-REQ-13); the result lands in this file's Notes, as the E01/E02 timing runs did.
- Risk note: this story opens the app's one unauthenticated surface — a wrong build there fails `INV-1`; the negative-test rows above and the `AD-5` allowlist check are the guard.
- Evidence deployed (E03-REQ-01..12): 2026-12-11 deployed to https://cyo-membership.vercel.app (commit `20d181d`); migrations `0002_digitization` + `0003_submissions` applied to production Neon (`eu-central-1`, no pooler — direct `DATABASE_URL`); prod checks: `/join` and `POST /api/join` open unauthenticated, `/api/submissions` and `/api/submissions/1/approve` → 401 unauthenticated, secretary sign-in works on prod. Smoke test by the secretary on the live site: submit → review → section → approve passed.
- Evidence KR-1.3 (E03-REQ-13, OKR-1): 2026-12-11 the secretary timed **5 real approvals** on https://cyo-membership.vercel.app: **41s, 38s, 52s, 29s, 45s** — all under 1 minute → **Passable band**, with 1 under 30s (29s) touching Good. Caveat for the next re-read: small registry at measurement; re-time per epic as volume grows (E01 precedent).
