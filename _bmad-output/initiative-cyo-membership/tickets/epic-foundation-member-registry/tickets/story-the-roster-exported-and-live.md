---
id: 3
type: story
title: "The roster, exported and live"
parent: epic-foundation-member-registry
covers: [E01-REQ-13, E01-REQ-18]
okrs: [OKR-1, OKR-2]
invariants: [INV-1, INV-3]
after: [1, 2]
refined: true
hitl: true
risk: medium
---

# The roster, exported and live

## Description

The registry goes real: the full member list exports to a PDF with contacts, and the app is live at its hosted address for both secretaries, where the KR-1.1 lookups are timed.

## Requirements

- **E01-REQ-13 — PDF export:** WHEN a secretary requests an export, the app shall produce a PDF of the full member list with contact details.
- **E01-REQ-18 (OKR-1) — KR-1.1 lookup timing:** WHEN E01's live check runs, the secretary shall record 5 real lookup timings by name or phone against the KR-1.1 Good band.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Members-only access), `INV-3` (Unique sequential numbers)
- Must not change: S1's and S2's registry behavior on the deployed site.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-13 | Request the export with a populated member list | A PDF downloads listing every member with contact details (member phone or guardian phone) | Manual |
| E01-REQ-18 (OKR-1) | 5 real lookups by name or phone on the deployed site | Each finishes under 10s, including filter by section or activity, from a phone | Timed manual |
| INV-1 | Unauthenticated request on the deployed site | Sign-in required for every page | Negative test |
| INV-3 | Check the number series after all three stories | Gapless, no reuse, visible on every record | DB check |

Verify: On the deployed address a secretary signs in from a phone, exports the full list to a PDF with contacts, and 5 real lookups by name or phone each finish under 10s.

## References

- parent — _bmad-output/initiative-cyo-membership/tickets/epic-foundation-member-registry/epic-foundation-member-registry.md, section Requirements
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, sections OKRs (KR-1.1), Epic map (E01)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Open question: OQ-3 hosting provider and budget — owner: user, with Winston — needed before the deployment in this story.
- Assumption: both secretary accounts are provisioned at hosting setup from credentials the user provides; the host is configured with basic security and no analytics on member data (PRD risk line).
