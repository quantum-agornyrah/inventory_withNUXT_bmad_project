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

- Decision: 2026-12-11 OQ-3 resolved (user, with Winston) — deploy to **Vercel Hobby + Neon Free Postgres**, both $0/mo. Binding conditions for this story's deployment: (1) a nightly `pg_dump` backup job shipped off-platform is **required** (Neon Free has no automatic backups); (2) Nitro `vercel` preset, connect via Neon's pooled connection string; (3) HTTPS from Vercel — set the session cookie `secure` flag here (deferred from S1/S2 review); (4) no analytics on member data (PRD); (5) wipe the six demo members and reset `number_series` before real records land. Upgrade path if free tiers bite: paid Neon, or move to Render/Fly.
- Assumption: both secretary accounts are provisioned at hosting setup from credentials the user provides; the host is configured with basic security and no analytics on member data (PRD risk line).
