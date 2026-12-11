---
title: "CYO Membership — UI System Refresh"
template: ux-system
label: "System UX Design"
version: 1.0.0
category: ux-product
description: "Initiative UX system: DESIGN.md visual tokens and EXPERIENCE.md shared IA, components, and accessibility."
not_for: "One epic's screen flows and mockups under an existing design system (`ux-epic`); corporate brand kit and logo (`brand-identity`); public marketing site (`website-design`); single-flow tool (`ux-quick`); single story fitting existing patterns (`bmad-build`)."
agents: [bmad-agent-ux-designer]
companions: [DESIGN.md, EXPERIENCE.md]
facilitation_order: [design-brief-and-foundation, visual-identity-and-tokens, information-architecture, component-and-state-patterns, interaction-and-accessibility, key-system-flows, artifacts-and-handoffs, open-questions]
status: final
created: 2026-12-11
updated: 2026-12-11
view: offer
mode: freeform
sources:
  - _bmad-output/initiative-cyo-membership/deferred-work.md
  - _bmad-output/initiative-cyo-membership/prd-cyo-membership/prd-cyo-membership.md
---

# CYO Membership — UI System Refresh

## Table of Contents

- [Design brief and foundation](#design-brief-and-foundation)
- [Visual identity and tokens](#visual-identity-and-tokens)
- [Information architecture](#information-architecture)
- [Component and state patterns](#component-and-state-patterns)
- [Interaction and accessibility](#interaction-and-accessibility)
- [Key system flows](#key-system-flows)
- [Artifacts and handoffs](#artifacts-and-handoffs)
- [Open questions](#open-questions)

## Design brief and foundation

The user (both CYO secretaries' developer) requested a full UI refinement pass — the polish deferred at story 1.3 acceptance ([deferred-work.md](../deferred-work.md)) — in their own words:

1. **All pages look bad** — refine with a **shadcn UI concept** and better design generally.
2. **Roster as a data table** — columns: number, name, contact number, and section (Young Apostles or other category), **paginated**, with a visible **total members** count.
3. **Parish logo** — supplied 2026-12-11: [imports/CYO-Logo__1_-removebg-preview.png](imports/CYO-Logo__1_-removebg-preview.png) (500×500 transparent PNG; letters transparent → white-chip-only rule).
4. **PDF export as a table** — proper headers, **no oversized fonts**, sensible text, better looking.
5. **Login page** — flex/align consistency, **eye show/hide password**, nicer supporting texts.
6. **Real signatures** — see the settled decision under Components.
7. **Palette** — dominant **white + green**, **yellow/gold** balancing accent.

- **Form factor:** responsive web; phones first-class (live digitize/registration), laptops for roster work.
- **Design-system posture:** shadcn-style token discipline (Raw → Semantic → Component) as a delta over the existing Nuxt CSS — no framework rewrite demanded.
- **Brand layer:** official CYO roundel; green sampled at `#006830`; gold accent designed around it.
- **Stakes:** internal tool in live production; accepted behavior (E01–E03) must not regress.

## Visual identity and tokens

Settled into [DESIGN.md](DESIGN.md): CYO green `#006830` (sampled from the logo) leads on white; deep green `#0C3B21` for brand text; green-soft `#E8F3EA` quiet fills; **gold `#F0B429` strictly under 5% as the attention role** (pending chips, active-tab underline) with dark text on gold, never gold text on white. System font stack (no CDNs), tabular numerals in all number columns, radius 8, one elevation, hairline borders, SVG icons only — no emoji.

## Information architecture

Settled into [EXPERIENCE.md#information-architecture](EXPERIENCE.md): one persistent app header (logo chip + wordmark, nav Members · Digitize · Submissions with a gold pending-count chip, secretary name + Sign out). Roster becomes a real paginated `<table>` — Number · Name · Contact · Section — 20 rows/page, newest first, "N members" total beside the title; rows become stacked cards below 720px, no horizontal scroll.

## Component and state patterns

Settled into [DESIGN.md#components](DESIGN.md) + [EXPERIENCE.md#component-patterns](EXPERIENCE.md): the roster table + pagination, password eye toggle, banners, skeleton/empty/error states, and the **signature pad**.

- Decision: 2026-12-11 (user) **signature** — the draw-with-finger pad lives on the **secretary side** (new member, edit, submission approval, digitize confirm); the **public /join form drops the signature field and its requirement entirely**. Build note: `members.declared_by` is `text NOT NULL` today — the build must decide storage (image column + derived "signed by {secretary}") in its plan; the UX contract fixes the *behavior*, not the schema.

## Interaction and accessibility

Settled into [EXPERIENCE.md#interaction-primitives](EXPERIENCE.md) and [EXPERIENCE.md#accessibility-floor](EXPERIENCE.md): no hover-only actions, 44px touch targets, Enter submits, filters reset to page 1, pagination-only (infinite scroll banned); AA token contrast, real table headers, labeled eye toggle and pad, visible focus rings.

## Key system flows

Settled into [EXPERIENCE.md#key-flows](EXPERIENCE.md): Efua's Monday register check (roster + count + search), Kwame's phone signup ending in Efua's approve-and-sign moment, and the drive-pile digitize flow with the new header count as its closing beat.

## Artifacts and handoffs

- `imports/CYO-Logo__1_-removebg-preview.png` — user-supplied logo; already staged at `public/cyo-logo.png` for the build.
- **Approved 2026-12-11 (user):** [mockups/ui-refresh-mock.html](mockups/ui-refresh-mock.html) (+ [mockups/mock-preview.png](mockups/mock-preview.png)) — header, roster table + pagination, signature pad, login, PDF; interactive (pad draws, eye toggles).
- Handoff path: slice a polish epic from this system via Sofia (`bmad-agent-po`), then `bmad-build` story by story; the PDF template spec in [DESIGN.md#pdf-export-template](DESIGN.md) travels with the export story.
- On conflict: DESIGN.md / EXPERIENCE.md win over any mock or import.

## Open questions

- **OQ-UI-1 — Signature storage shape:** drawn signature as image — new column/table and how `declared_by` (NOT NULL) is satisfied (suggested: "signed by {secretary name}" auto-filled). Owner: build plan (Winston seam only if it grows). Not blocking design.
- **OQ-UI-2 — Logo edge quality:** the removebg PNG may carry soft white fringing at small sizes; build should check the favicon at 32–64px and clean if needed. Owner: Amelia.
- **OQ-UI-3 — Dark mode:** explicitly out of scope for this pass (banned in anti-patterns); revisit only at real user request.
