---
type: epic
title: Polished interface
parent: initiative-cyo-membership
okrs: ["OKR-1"]
invariants: ["INV-1", "INV-2", "INV-5"]
sources:
  - _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/DESIGN.md
  - _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/EXPERIENCE.md
companions:
  - _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/ux-system-cyo-ui-refresh.md
  - _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/DESIGN.md
  - _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/EXPERIENCE.md
after: ["epic-foundation-member-registry", "epic-paper-form-digitization", "epic-online-registration-approval"]
refined: true
risk: medium
---

# Polished interface

## Description

Every page of the accepted app wears one approved design system: a green header with the parish roundel, a roster that is a real paginated register table with a live member count, drawn finger signatures on the secretary's forms (and none on the public form), and a PDF export that reads like a register page. Derives from the approved UX system [_bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/ux-system-cyo-ui-refresh.md](../../ux-system-cyo-ui-refresh/ux-system-cyo-ui-refresh.md) (DESIGN.md + EXPERIENCE.md, user-approved 2026-12-11 including the interactive mock). Post-PRD scope added with user approval — the polish deferred at story 1.3 ([deferred-work.md](../../deferred-work.md)).

## Outcome

The secretaries say the app "looks like a proper office tool": every page on the approved design, roster paginated with a visible member count, signatures drawn, export register-clean — with zero behavior changes beyond the one signature swap the user decided.

## OKRs

Rows this epic re-measures, verbatim from the initiative PRD's OKRs. E04 adds no new KR; it re-times the two secretary workflows after the interface change so the KR evidence stays honest post-refresh (E01 re-time precedent).

### OKR-1 — The secretary manages members from the app, not the paper pile

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| KR-1.2 | Paper form to confirmed searchable record | Manual: form unread until opened | Under 5 min per form | Under 2 min, extraction pre-fills 80% or more of fields correctly | Under 1 min | Courtesy re-time of 1 digitize at E04 close | S4 |
| KR-1.3 | Online submission to approved member | No online path | Under 1 min of secretary time per approval | Under 30s | Same, and the applicant is told the outcome | Courtesy re-time of 1 approval at E04 close | S4 |

## Invariants

- **INV-1 — Members-only access:** The app shall require an authenticated secretary for every page except the public registration form.
- **INV-2 — Human-confirmed digitization:** The app shall not mark a scanned form confirmed until a secretary reviews and confirms its extracted fields.
- **INV-5 — Sensitive data stays internal:** IF member record data (including medical and guardian information) is requested, THEN the app shall serve it only to an authenticated secretary.

## Requirements

- **E04-REQ-01 — Token skin:** The app shall draw every page's colors, type, and shape from the DESIGN.md token set.
- **E04-REQ-02 — Shared header:** The app shall show the same green header — logo chip, wordmark, nav, Sign out — on every signed-in page.
- **E04-REQ-03 — Logo rule and favicon:** The app shall show the roundel only on white chips at 32px or larger, and as the browser-tab favicon.
- **E04-REQ-04 — Pending count chip:** WHILE pending submissions exist, the app shall show their count in a gold chip kept current on the Submissions nav item.
- **E04-REQ-05 — Login card:** The app shall present login as the approved centered card with a password eye toggle.
- **E04-REQ-06 — Roster table:** The app shall list members in a data table: Number, Name, Contact, Section, with tabular numerals.
- **E04-REQ-07 — Pagination:** The roster shall paginate at 20 members per page, newest first, resetting to page 1 when a filter changes.
- **E04-REQ-08 — Member count:** The app shall show the listed members' count beside the roster title, live with active filters.
- **E04-REQ-09 — Phone layout:** BELOW 720px the app shall render each roster row as a stacked card, never scrolling sideways.
- **E04-REQ-10 — Secretary signature pad:** The four secretary forms shall require a drawn signature and show it on the member record.
- **E04-REQ-11 — Public form drops signature:** The public registration form shall show no signature field and accept submissions without one.
- **E04-REQ-12 — Register-clean export:** The PDF export shall follow the DESIGN.md export template, with nothing above 13pt.
- **E04-REQ-13 (OKR-1) — Secretary walkthrough and re-times:** WHEN E04's live check runs, the secretaries shall walk every page on phone and laptop, and time one digitize and one approval, recording both.

Design detail the short clauses point at: the header's active nav is gold-underlined with the secretary name at right (E04-REQ-02); "N members" beside the title, "1–20 of N" readout (E04-REQ-07/08); stacked cards keep the same order and pagination (E04-REQ-09); the eye preserves the caret, saving blocks on an empty pad (E04-REQ-05/10); export columns, repeating heads, totals, and motto footer per DESIGN.md (E04-REQ-12).

## Done when

- Every page matches the approved mock and DESIGN.md/EXPERIENCE.md, confirmed by the secretaries' phone-and-laptop walkthrough (E04-REQ-13).
- Roster is a paginated table (20/page, newest first) with the live member count, and phones show stacked cards with no sideways scroll (E04-REQ-06..09).
- Secretary flows save a drawn signature shown on the record; `/join` has no signature field and still submits (E04-REQ-10/11).
- The PDF export matches the DESIGN.md template (E04-REQ-12).
- No regressions: the five `scripts/verify-*.sh` stay green (only the one `/join` signature assertion may change for the deliberate swap), `npx nuxi typecheck` clean, and the KR-1.2/KR-1.3 courtesy re-times are recorded.

## Boundaries

- Deliberate change to accepted behavior (user decision 2026-12-11): the signature moves from typed-on-`/join` to drawn-on-secretary-forms — the only accepted-behavior change this epic may make.
- Non-goal: no dark mode (UX OQ-UI-3), no Tailwind/framework rewrite (token discipline rides the existing Nuxt CSS), no redesign of what the pages *do* — IA and flows are as accepted in E01–E03.
- The design contracts are the spec: [DESIGN.md](../../ux-system-cyo-ui-refresh/DESIGN.md) for visuals, [EXPERIENCE.md](../../ux-system-cyo-ui-refresh/EXPERIENCE.md) for behavior; on conflict they win over any mockup.
- Signature storage shape (UX OQ-UI-1) is settled in story 4.3's plan, not here; a Winston seam only if it outgrows that.

## References

- parent — _bmad-output/initiative-cyo-membership/initiative-cyo-membership.md, section Capabilities (post-PRD addition)
- ux — _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/ux-system-cyo-ui-refresh.md, sections Design brief, Component and state patterns
- design — _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/DESIGN.md, sections Colors, Components, PDF Export Template
- experience — _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/EXPERIENCE.md, sections Roster Table, Component Patterns, State Patterns, PDF Export
- mock — _bmad-output/initiative-cyo-membership/ux-system-cyo-ui-refresh/mockups/ui-refresh-mock.html (approved 2026-12-11)
- deferred-from — _bmad-output/initiative-cyo-membership/deferred-work.md, UI polish entry (story 1.3)

## Notes

- Decision: 2026-12-11 (user) **slice approved** as four ordered stories: 4.1 tokens + header + favicon + login, 4.2 roster table + pagination + count + mobile cards, 4.3 signature pad + `/join` removal, 4.4 PDF rebuild + epic-end walkthrough. 4.2 and 4.3 share the CSS lane — run them one after another, not in parallel.
- Decision: 2026-12-11 refined without a `prd-epic` (E03 pattern): the approved UX system (DESIGN.md + EXPERIENCE.md + approved mock) is the epic contract; no new product discovery remained, so no John pass — the user approved the contracts and this slice directly.
- Decision: 2026-12-11 (user, inverting the UX proposal) **signature swap** — the pad lives on secretary forms (new, edit, approval, digitize-confirm); `/join` drops the signature field and requirement entirely (E04-REQ-10/11). Server validation (`server/utils/validation.ts`) and `members.declared_by NOT NULL` must follow in 4.3's plan.
- Risk note (epic-level `medium`): 4.3 touches accepted E02/E03 flows; the guard is the five verify scripts staying green with only the one signature assertion updated.
- No `arch-epic` chat (E01/E02/E03 precedent was a seam only when unauthenticated surfaces or new schemas moved — here the only schema touch is signature storage, scoped inside story 4.3's plan; escalate to Winston only if that plan outgrows the story).
