---
type: epic
title: Foundation & member registry
parent: initiative-cyo-membership
covers: ["CAP-1", "CAP-2"]
okrs: ["OKR-1", "OKR-2"]
invariants: ["INV-1", "INV-3", "INV-5"]
sources:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
companions:
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
refined: true
status: done
risk: medium
---

# Foundation & member registry

## Description

The hosted Nuxt app is live and the two secretaries manage members from it: every member record carries the registration form's fields (sections A–H), members are searchable and filterable, added and edited manually with a sequential membership number, soft-deletable with restore, and the full list exports to PDF with contacts. Derives from the [initiative PRD](../../prd-cyo-membership/prd-cyo-membership.md) — Capabilities (CAP-1, CAP-2), Epic map (E01), Journeys (UJ-3, UJ-4).

## Outcome

A secretary finds any member by name or phone in under a minute from a phone, and the member record stays complete, numbered, and exportable.

## OKRs

Rows this epic moves, verbatim from the initiative PRD's OKRs.

### OKR-1 — The secretary manages members from the app, not the paper pile

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-1.1 | Time to find a member's contact by name or phone | Rummaging through files; unmeasured | Under 30s for any member | Under 10s, including filter by section or activity | One screen shows member, guardian and activities in under 10s | Time 5 real lookups after E01 ships; re-read per epic | S2, S3 |

### OKR-2 — The membership data is complete and trustworthy

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-2.2 | Membership number integrity | No numbers held in one place | Zero reused or missing numbers (INV-3) | Same, number visible on every record | Same, gapless series | App check at any time | S1, S3 |

## Invariants

- **INV-1 — Members-only access:** The app shall require an authenticated secretary for every page except the public registration form.
- **INV-3 — Unique sequential numbers:** The app shall assign each approved member exactly one membership number from one sequential series without reusing or reassigning a number.
- **INV-5 — Sensitive data stays internal:** IF member record data (including medical and guardian information) is requested, THEN the app shall serve it only to an authenticated secretary.

## Requirements

- **E01-REQ-01 — Member record fields:** The app shall store a member record carrying every field of the registration form (sections A–H).
- **E01-REQ-02 — Add with number:** WHEN a secretary saves a new member, the app shall create the record and assign the next membership number.
- **E01-REQ-03 — Number format:** The app shall display each member's number in the form CYO-NNNN (e.g. CYO-0001).
- **E01-REQ-04 — Edit keeps number:** WHEN a secretary saves changes to a member, the app shall persist the changes and keep the member's number unchanged.
- **E01-REQ-05 — Member list:** The app shall show the member list with each member's name, section, and membership number.
- **E01-REQ-06 — Search:** WHEN a secretary searches by name or phone, the app shall list the matching members.
- **E01-REQ-07 — Filter:** WHEN a secretary filters by section, activity, or status, the app shall show only the matching members.
- **E01-REQ-08 — Member detail:** WHEN a secretary opens a member, the app shall show every stored field including guardian, medical, activities, and photo consent.
- **E01-REQ-09 — Soft delete:** WHEN a secretary deletes a member, the app shall mark the record deleted, hide it from the active list, and keep its number.
- **E01-REQ-10 — Restore:** WHEN a secretary restores a deleted member, the app shall return the record to the active list with its original number.
- **E01-REQ-11 — Login:** WHEN a secretary signs in with valid credentials, the app shall open the member list.
- **E01-REQ-12 — Access gate:** The app shall require an authenticated secretary for every page.
- **E01-REQ-13 — PDF export:** WHEN a secretary requests an export, the app shall produce a PDF of the full member list with contact details.
- **E01-REQ-14 — Responsive:** The app shall present every page on phone and laptop screen sizes.
- **E01-REQ-15 — No matches:** IF a search or filter matches no members, THEN the app shall show an empty result with a clear "no members found" message.
- **E01-REQ-16 — Bad sign-in:** IF a secretary signs in with invalid credentials, THEN the app shall refuse access and show an error.
- **E01-REQ-17 — Missing contact:** IF a member is saved without a member phone or guardian phone, THEN the app shall mark the record as missing a usable contact.
- **E01-REQ-18 (OKR-1) — KR-1.1 lookup timing:** WHEN E01's live check runs, the secretary shall record 5 real lookup timings by name or phone against the KR-1.1 Good band.
- **E01-REQ-19 (OKR-2) — KR-2.2 number-series check:** WHEN a number-series check runs, the secretary shall record the result: zero reused or missing numbers and a gapless series.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | A secretary signs in, adds a member through the full form, and the numbered member appears in the list with a complete detail page | E01-REQ-01, E01-REQ-02, E01-REQ-03, E01-REQ-05, E01-REQ-08, E01-REQ-11, E01-REQ-12, E01-REQ-14, E01-REQ-16, E01-REQ-17, E01-REQ-19 | INV-1, INV-3, INV-5 | OKR-2 |
| **S2** | A secretary finds a member by search or filter, edits the record, and deletes or restores it with the number kept | E01-REQ-04, E01-REQ-06, E01-REQ-07, E01-REQ-09, E01-REQ-10, E01-REQ-15 | INV-3, INV-5 | OKR-1 |
| **S3** | The full list exports to PDF with contacts, and the app is live at the hosted address for both secretaries | E01-REQ-13, E01-REQ-18 | INV-1, INV-3 | OKR-1, OKR-2 |

## Done when

- KR-1.1 at Good: 5 real lookups each find a member's contact by name or phone in under 10s, including filter by section or activity, from a phone.
- KR-2.2: zero reused or missing membership numbers, the series gapless, the number visible on every record.
- INV-1: an unauthenticated request for any page is refused; both secretaries can sign in.
- INV-3: numbers are assigned sequentially on save and never reused, including after a soft delete and restore.
- The full member list exports to a PDF with contact details.
- The app is live at a hosted address and works from phone and laptop.

## Boundaries

- Non-goal: no paper-form digitization (E02) or online registration and approval (E03).
- Non-goal: no notifications, no member portal, no DOCX or filtered-subset export.
- Non-goal: no role split — both secretary accounts have full rights.
- Touch point: hosting (app, Postgres, file storage) — a person provisions it before the S3 deployment (OQ-3); owner: epic-foundation-member-registry.

## References

- parent — _bmad-output/initiative-cyo-membership/initiative-cyo-membership.md, section Capabilities
- prd — _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md, sections Epic map (E01), Journeys (UJ-3, UJ-4), Capabilities Matrix
- source — _bmad-output/initiative-cyo-membership/prd-cyo-membership/CYO-FORM.jpg, registration form sections A–H

## Notes

- Decision: 2026-12-10 member record deletion is a soft delete with restore, and the number is kept (OQ-4, user confirmed).
- Decision: 2026-12-10 no architecture spine commissioned (Winston's offer skipped); the stack (Nuxt 3 + TypeScript, Pinia, Nitro + Postgres) is fixed in the initiative Notes and AGENTS.md, and the remaining shared technical decisions — Postgres schema, secretary auth, file storage, PDF export approach, and the PRD's minors' data security handling (hosting with basic security, no analytics on member data) — are settled as human decisions in the stories that carry them.
- Decision: 2026-12-10 no UX design pass commissioned for v1 (Sally's offer skipped); the interface is built from the PRD journeys and the registration form's layout; a UX pass can be requested before any story's build.
- Open question: OQ-1 what a manual lookup costs today (time, missed follow-ups) — owner: user — sharpens the KR-1.1 bands; does not block the build.
- Decision: 2026-12-11 OQ-3 resolved — hosting is **Vercel (Hobby, $0) + Neon Free Postgres ($0)**, user's choice over Render (~$13/mo) and Fly (~$6–9/mo) (Winston's lean) on budget grounds. Binding mitigation: because Neon Free has no automatic backups, the S3 deployment **must** include a nightly `pg_dump` backup job shipped off-platform (e.g. parish Drive). Conditions: deploy via Nitro's `vercel` preset; app connects with Neon's **pooled** connection string; HTTPS is provided by Vercel (deferred cookie `secure` flag lands here); no analytics on member data (PRD); upgrade path to paid Neon or Render/Fly if free-tier limits or terms bite. Data hygiene: wipe the six demo members and reset `number_series` before real records land.
- **EPIC ACCEPTED 2026-12-11.** All "Done when" criteria hold with evidence in the story files: KR-1.1 at Good (5 phone timings on mobile data: 4s/6s/3s/5s/7s, all < 10s — caveat: 2-member registry, re-read per PRD as it grows); KR-2.2 (in-app check: gapless to CYO-0002, next CYO-0003, zero reused/missing); INV-1 (external probes: pages 302→/login, all APIs 401 unauthenticated; both secretaries sign in on the live site); INV-3 (drill member CYO-0001 soft-deleted, number never reused); PDF export with contacts downloaded on phone and laptop; app live at https://cyo-membership.vercel.app with nightly pg_dump backups (drill run #3 green, 90-day artifacts). Deferred to post-features pass: UI/brand polish (see deferred-work.md).
