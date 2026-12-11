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
- Evidence KR-2.2 / INV-3 (deployed DB): 2026-12-11 `/api/numbers/check` signed in → `ok=true`, `totalMembers=2`, `reusedNumbers=[]`, `missingNumbers=[]`, statement: "Zero reused or missing numbers: gapless CYO-NNNN series up to CYO-0002, next number CYO-0003." (CYO-0001 was consumed by the documented API drill member, soft-deleted; INV-3 forbids reuse — first real member is CYO-0002.)
- Evidence deployed INV-1 + E01-REQ-13: 2026-12-11 external probes — `/` → 302 `/login`; `/api/members`, `/api/members/export`, `/api/auth/me` → 401 unauthenticated; export serves no PDF body without a session; http→https 308; secretary confirmed on the live site: sign-in both accounts, Export PDF downloads with contacts, `cyo_session` cookie shows Secure + HttpOnly in DevTools.
- Deploy-time defect found & fixed: filling **Age** made Save silently do nothing (`v-model` on `type=number` wrote a number into a string field; crash before submit). Reproduced in headless Chrome, fixed + browser-verified, commits `2b07d26` (+ plan note `4c9ca19`); lesson logged in the plan.
- Evidence KR-1.1 (E01-REQ-18, OKR-1): 2026-12-11 the secretary timed **5 real lookups from a phone on mobile data** on https://cyo-membership.vercel.app: **4s, 6s, 3s, 5s, 7s** — all under 10s → **Good band** (name, phone digits, section filter, activity filter, one combo). Caveat for the next re-read: registry held 2 members at measurement; the PRD prescribes re-timing per epic as the list grows.
