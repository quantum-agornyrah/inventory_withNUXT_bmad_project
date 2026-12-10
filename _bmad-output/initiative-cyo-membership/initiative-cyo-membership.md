---
type: initiative
title: CYO Membership
parent: none
status: in-progress
---

# CYO Membership

Membership records app for St. John the Baptist Parish Catholic Youth Organization (CYO): digitizes the paper registration forms from the membership drive, keeps a searchable record of all members, and offers the same registration online with a secretary approval step.

**Sources:** [PRD](prd-cyo-membership/prd-cyo-membership.md) · [CYO registration form (scan)](prd-cyo-membership/CYO-FORM.jpg)

## Requirements

- (settle from the PRD when Sofia refines this initiative)

## Constraints

- Internal tool only — no member-facing accounts; two secretary logins with full rights
- Members include minors (6–18+); data includes medical and guardian information
- Handwritten paper forms are the digitization source — extraction is a pre-fill, always confirmed by a secretary

## Done when

- (settle when the epic map is agreed)

## Notes

- Membership numbers are auto-assigned sequentially on approval (e.g. CYO-0001)
- Hosted responsive web app (Nuxt 3 + TypeScript, Pinia, Nitro + Postgres) — accessed from laptops/phones, no desktop or mobile app
