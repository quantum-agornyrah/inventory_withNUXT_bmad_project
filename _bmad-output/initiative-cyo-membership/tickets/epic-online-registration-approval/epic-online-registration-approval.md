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
after: ["epic-foundation-member-registry"]
refined: false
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
| KR-1.3 | Online submission to approved member | No online path | Under 1 min of secretary time per approval | Under 30s | Same, and the applicant is told the outcome | Time 5 submissions during E03 | — |

### OKR-2 — The membership data is complete and trustworthy

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-2.2 | Membership number integrity | No numbers held in one place | Zero reused or missing numbers (INV-3) | Same, number visible on every record | Same, gapless series | App check at any time | — |

## Invariants

- **INV-1 — Members-only access:** The app shall require an authenticated secretary for every page except the public registration form.
- **INV-3 — Unique sequential numbers:** The app shall assign each approved member exactly one membership number from one sequential series without reusing or reassigning a number.
- **INV-4 — Source of record:** The app shall keep the original scan or online submission linked to the member record it produced.
- **INV-5 — Sensitive data stays internal:** IF member record data (including medical and guardian information) is requested, THEN the app shall serve it only to an authenticated secretary.

## Done when

- KR-1.3 at Passable: an online submission becomes an approved member in under 1 minute of secretary time.
- INV-1: the public form is the only page not behind a secretary login; a pending submission is visible only to secretaries.
- INV-3: an approved submission receives exactly one sequential number, never reused.
- INV-4: the submission stays linked to the member it produced.

## Boundaries

- Non-goal: no notification of the outcome to the applicant in v1 — Later.
- Non-goal: no paper-form digitization (E02).
- Waits on epic-foundation-member-registry: approval creates and numbers the member through E01's registry, login, and numbering (PRD UJ-2).
- The form's "For Official Use Only" block (number, section) is handled by the app, not the applicant.

## References

- parent — _bmad-output/initiative-cyo-membership/initiative-cyo-membership.md, section Capabilities
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, sections Epic map (E03), Journeys (UJ-2), OKRs (KR-1.3)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Open question: OQ-5 rejection of an online submission: notify the applicant? keep the data? — owner: user — needed at refinement.
- Open question: OQ-6 whether membership drives repeat on a schedule (seasonal load, planning) — owner: user — nice to have before this epic.
- Waits on epic-foundation-member-registry because: approval creates an active, numbered member through E01's registry.
