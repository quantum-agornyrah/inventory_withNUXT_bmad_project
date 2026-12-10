---
type: epic
title: Paper form digitization
parent: initiative-cyo-membership
covers: ["CAP-3"]
okrs: ["OKR-1", "OKR-2"]
invariants: ["INV-1", "INV-2", "INV-3", "INV-4", "INV-5"]
sources:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
companions:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
after: ["epic-foundation-member-registry"]
refined: false
risk: high
---

# Paper form digitization

## Description

A photographed paper form becomes a confirmed, searchable member record with the scan attached, in under 5 minutes of secretary time: the secretary uploads the scan, extraction proposes the fields, and a review screen confirms or corrects every field before the record is saved. Derives from the [initiative PRD](../../prd-cyo-membership/prd-cyo-membership.md) — Capabilities (CAP-3), Epic map (E02), Journey (UJ-1).

## Outcome

A secretary turns a real drive form into a searchable record in under 5 minutes, and all 15 drive forms are digitized within 2 weeks of shipping.

## OKRs

Rows this epic moves, verbatim from the initiative PRD's OKRs; stories settle at refinement.

### OKR-1 — The secretary manages members from the app, not the paper pile

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-1.2 | Paper form to confirmed searchable record | Manual: form unread until opened | Under 5 min per form | Under 2 min, extraction pre-fills 80% or more of fields correctly | Under 1 min | Time 5 real drive forms during E02 | — |

### OKR-2 — The membership data is complete and trustworthy

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-2.1 | Drive forms digitized | 0 of 15 | 15 of 15 within 2 weeks of E02 shipping | 15 of 15 within 1 week | Every future drive's forms digitized within 1 week | App count vs drive count | — |

Counter-metric: correction rate on extracted fields — IF it exceeds 30%, THEN extraction is not pre-filling and this epic falls back to blank entry with the scan attached.

## Invariants

- **INV-1 — Members-only access:** The app shall require an authenticated secretary for every page except the public registration form.
- **INV-2 — Human-confirmed digitization:** The app shall not mark a scanned form confirmed until a secretary reviews and confirms its extracted fields.
- **INV-3 — Unique sequential numbers:** The app shall assign each approved member exactly one membership number from one sequential series without reusing or reassigning a number.
- **INV-4 — Source of record:** The app shall keep the original scan or online submission linked to the member record it produced.
- **INV-5 — Sensitive data stays internal:** IF member record data (including medical and guardian information) is requested, THEN the app shall serve it only to an authenticated secretary.

## Done when

- KR-1.2 at Passable: one real photographed form becomes a confirmed, searchable record in under 5 minutes of secretary time, with the scan attached.
- KR-2.1 at Passable: 15 of 15 drive forms digitized within 2 weeks of shipping.
- INV-2: no scanned form is marked confirmed without a secretary's review.
- INV-4: every confirmed record keeps its scan linked.

## Boundaries

- Non-goal: no online registration (E03), no member portal, no notification of digitization to anyone.
- Waits on epic-foundation-member-registry: the digitized member is created, numbered, and stored through E01's registry, login, and numbering (PRD UJ-1).
- Touch point: text extraction for handwritten forms — a scan goes in, proposed field values come out; the approach or vendor is decided at inception (OQ-2); owner: epic-paper-form-digitization.

## References

- parent — _bmad-output/initiative-cyo-membership/initiative-cyo-membership.md, section Capabilities
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, sections Epic map (E02), Journeys (UJ-1), OKRs (KR-1.2, KR-2.1)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Open question: OQ-2 text-extraction approach or vendor for handwritten forms — owner: Winston, with the user — needed at inception.
- Waits on epic-foundation-member-registry because: a confirmed form creates an active, numbered member through E01's registry.
