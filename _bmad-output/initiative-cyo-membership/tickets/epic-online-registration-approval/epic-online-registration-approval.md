---
type: epic
title: Online registration & approval
parent: initiative-cyo-membership
covers: ["CAP-4"]
okrs: ["OKR-1", "OKR-2"]
invariants: ["INV-1", "INV-3", "INV-4", "INV-5"]
sources:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
companions:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
  - _bmad-output/initiative-cyo-membership/tickets/epic-online-registration-approval/arch-epic-online-registration-approval/arch-epic-online-registration-approval.md
after: ["epic-foundation-member-registry"]
refined: true
status: done
risk: low
---

# Online registration & approval

## Description

An applicant or parent fills a public web form mirroring the registration form, the submission lands in a pending list only secretaries can see, and a secretary approves it into an active, numbered member or rejects it. Derives from the [initiative PRD](../../prd-cyo-membership/prd-cyo-membership.md) — Capabilities (CAP-4), Epic map (E03), Journey (UJ-2).

## Outcome

An online submission becomes an approved, numbered member in under 5 minutes of secretary time.

## OKRs

Rows this epic moves, verbatim from the initiative PRD's OKRs; stories settle at refinement.

### OKR-1 — The secretary manages members from the app, not the paper pile

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-1.3 | Online submission to approved member | No online path | Under 1 min of secretary time per approval | Under 30s | Same, and the applicant is told the outcome | Time 5 submissions during E03 | S1 |

### OKR-2 — The membership data is complete and trustworthy

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-2.2 | Membership number integrity | No numbers held in one place | Zero reused or missing numbers (INV-3) | Same, number visible on every record | Same, gapless series | App check at any time | see Notes |

## Invariants

- **INV-1 — Members-only access:** The app shall require an authenticated secretary for every page except the public registration form.
- **INV-3 — Unique sequential numbers:** The app shall assign each approved member exactly one membership number from one sequential series without reusing or reassigning a number.
- **INV-4 — Source of record:** The app shall keep the original scan or online submission linked to the member record it produced.
- **INV-5 — Sensitive data stays internal:** IF member record data (including medical and guardian information) is requested, THEN the app shall serve it only to an authenticated secretary.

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
- **E03-REQ-13 (OKR-1) — KR-1.3 timing:** WHEN E03's live check runs, the secretary shall record 5 real approval timings against the KR-1.3 bands.

## Done when

- KR-1.3 at Passable: an online submission becomes an approved member in under 1 minute of secretary time.
- INV-1: the public form is the only page not behind a secretary login; a pending submission is visible only to secretaries.
- INV-3: an approved submission receives exactly one sequential number, never reused.
- INV-4: the submission stays linked to the member it produced.
- A rejected submission stays visible to secretaries only and can be approved later (E03-REQ-09/10).

## Boundaries

- Non-goal: no notification of the outcome to the applicant in v1 — Later.
- Non-goal: no paper-form digitization (E02).
- Waits on epic-foundation-member-registry: approval creates and numbers the member through E01's registry, login, and numbering (PRD UJ-2).
- The form's "For Official Use Only" block (number, section) is handled by the app, not the applicant.

## References

- parent — _bmad-output/initiative-cyo-membership/initiative-cyo-membership.md, section Capabilities
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, sections Epic map (E03), Journeys (UJ-2), OKRs (KR-1.3)
- architecture — _bmad-output/initiative-cyo-membership/tickets/epic-online-registration-approval/arch-epic-online-registration-approval/arch-epic-online-registration-approval.md, sections Story seam contracts, Data schema and migrations, Invariants and decisions (AD-5..9)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Decision: 2026-12-11 (user) **E03 accepted** — closure check passed against `Done when`: KR-1.3 at Passable (5 real approval timings 41s/38s/52s/29s/45s, recorded in story 3.1's Notes), INV-1/3/4/5 verified in `verify-e03-s1.sh` (52 checks) plus live probes on https://cyo-membership.vercel.app, and the secretary's smoke test (submit → review → approve) passed on the deployed site. Single story 3.1 (`done`) covers all 13 requirements.
- Decision: 2026-12-11 (user) OQ-5 settled: rejection marks the submission rejected and keeps it, visible to secretaries only, approvable later; no applicant notification in v1 (PRD Later).
- Decision: 2026-12-11 (user) OQ-6 settled: membership drives repeat at least annually (PRD assumption confirmed).
- Decision: 2026-12-11 refined without a `prd-epic` (same gate call as E02, user approved): the parent PRD settles UJ-2's flow, the A–H mirror, app-handled "For Official Use Only" fields, secretary-only visibility, and the no-notification v1 answer; requirements above derive from it plus the OQ-5 ruling.
- Decision: 2026-12-11 (user) no `ux-epic` pass (E01/E02 pattern extended): the public form reuses `MemberForm.vue`'s field set; styling rides the deferred polish pass.
- Decision: 2026-12-11 (user) Winston `arch-epic` pass in a fresh chat before story slicing — the public unauthenticated endpoint (the app's only INV-1 exception), the submission state machine (pending/approved/rejected), and the approval seam into E01's numbering.
- Waits on epic-foundation-member-registry because: approval creates an active, numbered member through E01's registry (PRD Epic map, confirmed 2026-12-10).
- Decision: 2026-12-11 (user) one-story slice approved: "A submission becomes a member" carries all 13 requirements with the KR-1.3 timing run as its human step; a separate rejected/pending-queue tail story was declined — it shares the approve route, queue page, and state machine with the vertical journey (one code lane, verified in one sitting).
- Note (closed-loop OKR): `tickets.py trace` lists OKR-2 unmapped here because no E03 requirement carries its tag — KR-2.2's measure ("zero reused or missing numbers, app check at any time") ships as E01's number-series check; story 3.1 claims OKR-2 because approvals draw from that same series, proven by its next-number and no-burn DB checks.
