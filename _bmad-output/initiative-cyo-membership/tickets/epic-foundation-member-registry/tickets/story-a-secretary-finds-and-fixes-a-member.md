---
id: 2
type: story
title: "A secretary finds and fixes a member"
parent: epic-foundation-member-registry
covers: [E01-REQ-04, E01-REQ-06, E01-REQ-07, E01-REQ-09, E01-REQ-10, E01-REQ-15]
okrs: [OKR-1]
invariants: [INV-3, INV-5]
after: [1]
refined: true
hitl: false
risk: low
---

# A secretary finds and fixes a member

## Description

The lookup and correction journey: a secretary finds a member by search or filter, edits the record, and deletes or restores a record with its number kept — the flows behind KR-1.1.

## Requirements

- **E01-REQ-04 — Edit keeps number:** WHEN a secretary saves changes to a member, the app shall persist the changes and keep the member's number unchanged.
- **E01-REQ-06 — Search:** WHEN a secretary searches by name or phone, the app shall list the matching members.
- **E01-REQ-07 — Filter:** WHEN a secretary filters by section, activity, or status, the app shall show only the matching members.
- **E01-REQ-09 — Soft delete:** WHEN a secretary deletes a member, the app shall mark the record deleted, hide it from the active list, and keep its number.
- **E01-REQ-10 — Restore:** WHEN a secretary restores a deleted member, the app shall return the record to the active list with its original number.
- **E01-REQ-15 — No matches:** IF a search or filter matches no members, THEN the app shall show an empty result with a clear "no members found" message.

## Invariants & Boundaries

- Binding invariants: `INV-3` (Unique sequential numbers), `INV-5` (Sensitive data stays internal)
- Must not change: S1's add flow, number assignment, and access gate.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-06 | Search an existing member by name; then by phone | Both return the member | Manual |
| E01-REQ-07 | Filter by a section with known members; then by an activity | Only matching members shown | Manual |
| E01-REQ-15 | Search a name that matches nothing | "no members found" message; no error | Negative test |
| E01-REQ-04 | Edit a member's field and save | The change persists; the number is unchanged | Manual + DB check |
| E01-REQ-09 | Delete a member | Hidden from the active list; the next added member does not reuse the deleted number | Manual + DB check |
| E01-REQ-10 | Restore the deleted member | Back in the active list with its original number | Manual |
| INV-5 | Unauthenticated request for a search result or member detail | Sign-in required; member data not served | Negative test |

Verify: A secretary finds a member by phone, filters to one section, edits a field and sees it saved, then deletes a member and restores it with the same number.

## References

- parent — _bmad-output/initiative-cyo-membership/tickets/epic-foundation-member-registry/epic-foundation-member-registry.md, section Requirements
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, section Journeys (UJ-3)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Open question: OQ-1 what a manual lookup costs today (time, missed follow-ups) — owner: user — sharpens the KR-1.1 bands; does not block this story.
