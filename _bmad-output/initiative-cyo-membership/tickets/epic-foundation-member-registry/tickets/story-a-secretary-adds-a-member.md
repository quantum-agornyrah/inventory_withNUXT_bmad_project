---
id: 1
type: story
title: "A secretary adds a member"
parent: epic-foundation-member-registry
covers: [E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-05, E01-REQ-08, E01-REQ-11, E01-REQ-12, E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-19]
okrs: [OKR-2]
invariants: [INV-1, INV-3, INV-5]
after: []
refined: true
hitl: false
risk: medium
---

# A secretary adds a member

## Description

The app's baseline: a secretary signs in, adds a member with the registration form's fields, and the numbered member appears in the list with a complete detail page — the first working end-to-end slice of the registry.

## Requirements

- **E01-REQ-01 — Member record fields:** The app shall store a member record carrying every field of the registration form (sections A–H).
- **E01-REQ-02 — Add with number:** WHEN a secretary saves a new member, the app shall create the record and assign the next membership number.
- **E01-REQ-03 — Number format:** The app shall display each member's number in the form CYO-NNNN (e.g. CYO-0001).
- **E01-REQ-05 — Member list:** The app shall show the member list with each member's name, section, and membership number.
- **E01-REQ-08 — Member detail:** WHEN a secretary opens a member, the app shall show every stored field including guardian, medical, activities, and photo consent.
- **E01-REQ-11 — Login:** WHEN a secretary signs in with valid credentials, the app shall open the member list.
- **E01-REQ-12 — Access gate:** The app shall require an authenticated secretary for every page.
- **E01-REQ-14 — Responsive:** The app shall present every page on phone and laptop screen sizes.
- **E01-REQ-16 — Bad sign-in:** IF a secretary signs in with invalid credentials, THEN the app shall refuse access and show an error.
- **E01-REQ-17 — Missing contact:** IF a member is saved without a member phone or guardian phone, THEN the app shall mark the record as missing a usable contact.
- **E01-REQ-19 (OKR-2) — KR-2.2 number-series check:** WHEN a number-series check runs, the secretary shall record the result: zero reused or missing numbers and a gapless series.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Members-only access), `INV-3` (Unique sequential numbers), `INV-5` (Sensitive data stays internal)

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01-REQ-11 | Valid secretary credentials | The member list opens | Manual in browser |
| E01-REQ-16 | Invalid credentials | Access refused with an error; no member data shown | Negative test |
| E01-REQ-12 | Unauthenticated request for any page | Sign-in required; page content not served | Negative test |
| E01-REQ-01, E01-REQ-02 | Save a new member with the full form, then a second | Both records created; numbered CYO-0001 and CYO-0002 | Manual + DB check |
| E01-REQ-03 | Open the list and a member's detail | The number shows as CYO-NNNN | Manual |
| E01-REQ-05 | Open the member list | Name, section, and number shown per member | Manual |
| E01-REQ-08 | Open a saved member | Every stored field shown, including guardian, medical, activities, photo consent | Manual |
| E01-REQ-14 | Open the list and a detail on phone and laptop screen sizes | Both usable without horizontal scrolling | Manual |
| E01-REQ-17 | Save a member with neither a member phone nor a guardian phone | The record is marked missing a usable contact | Negative test |
| E01-REQ-19 (OKR-2) | Check the number series after adding members | Zero reused or missing numbers; gapless CYO-NNNN series | DB check |

Verify: A secretary signs in from a laptop and a phone, adds one member, and the member shows in the list with a CYO number while the detail page shows every stored field, including guardian and medical.

## References

- parent — _bmad-output/initiative-cyo-membership/tickets/epic-foundation-member-registry/epic-foundation-member-registry.md, section Requirements
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, section Journeys (UJ-4)
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Assumption: the two secretary accounts are seeded locally for this story's sign-in; production provisioning happens at hosting setup in S3.
