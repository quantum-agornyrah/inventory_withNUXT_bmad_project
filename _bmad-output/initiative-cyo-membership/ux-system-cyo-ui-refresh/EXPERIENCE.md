---
name: CYO Membership — Experience Spine
status: final
sources:
  - ../../../prd-cyo-membership/prd-cyo-membership.md
  - ../tickets/epic-online-registration-approval/epic-online-registration-approval.md
  - ../tickets/epic-foundation-member-registry/epic-foundation-member-registry.md
updated: 2026-12-11
---

# CYO Membership — Experience Spine

## Foundation

Responsive web app for two parish secretaries plus one public page for applicants. Phones are first-class (live digitize and registration runs happen on phones); laptops carry the roster work. All existing accepted behavior (E01–E03) is preserved — this spine refines how it looks and feels, never what it does. Visual tokens: [DESIGN.md](DESIGN.md); on conflict this spine wins over any mockup.

## Information Architecture

| Surface | Reached from | Purpose |
|---|---|---|
| Members (roster) | Header "Members" / app open | Paginated data table of members; search, filters, export |
| Member detail | Roster row tap | Full record, source scan/submission link, edit/delete |
| New member | Roster "Add member" | Secretary-entry form (sections A–H) with signature pad |
| Digitize | Header "Digitize" | Photograph a paper form → review → confirm into a member |
| Submissions | Header "Submissions" (gold count chip when pending) | Review queue: approve (assign section + sign) / reject |
| Join (public) | Direct link, no login | A–H registration form; **no signature field** |
| Login | Any unauthenticated visit | Secretary sign-in |

The header is the single persistent chrome: logo chip + wordmark left, nav center, `{name}` + Sign out right. Nav badge rule: pending submissions count in a gold chip; digitize queue count sits inside its page, not the header. Modals stack one level deep.

## Roster Table

Columns: **Number** (`CYO-NNNN` pill) · **Name** · **Contact** · **Section** (badge — e.g. Young Apostles) · right-aligned row chevron. Behavior:

- 20 rows per page, newest first; pager "1–20 of 23" + numbered pages; deleted members excluded unless Status filter says otherwise.
- Total count "N members" beside the page title — active count, live with filters.
- Search (name/phone) and Section/Activity/Status filters keep current server behavior; filters re-run server-side and reset to page 1.
- Tapping any row opens the member as today.
- Below 720px each row becomes a stacked card — Number + Name primary line, Contact + Section second line; same order, same pagination. No horizontal scrolling, ever.

## Voice and Tone

Plain parish-office English; short verbs; no cheerleading, no emoji in UI copy.

| Do | Don't |
|---|---|
| "Add member" | "+ New Member 🎉" |
| "23 members" | "Wow, you already have 23 members!" |
| "Saved. CYO-0024 is on the register." | "Record created successfully!" |
| "No members match “kojo”." | "Oops! Nothing found 😕" |
| "Rejected — kept for review." | "Submission denied." |
| Motto stays: "For God and Ghana · Thanks Be to God" (login + PDF footer) | Motto sprinkled elsewhere |

## Component Patterns

Behavioral; visuals in [DESIGN.md](DESIGN.md#components).

| Component | Use | Behavioral rules |
|---|---|---|
| App header | All pages | Active nav = gold underline; pending-submissions gold chip; Sign out clears session and returns to login |
| Password eye | Login, any password field | Ghost button inside field right edge; toggles `type` preserving caret; `aria-label` "Show password"/"Hide password"; state not persisted |
| Data table | Roster | See Roster Table; row is one link; keyboard Tab reaches each row |
| Pagination | Roster | Current page filled green; disabled ‹ › at ends; page buttons ≥44px touch targets |
| Signature pad | New / edit / submission-review approve / digitize-confirm | Draw with finger, stylus, or mouse; touch-draw must not scroll the page (`touch-action: none`); Clear empties; required on secretary flows — same gate `declared_by` holds today; /join never shows it |
| Section picker (approval) | Submission review | Radio/segment of CYO sections; required before Approve (today's behavior, restyled) |
| Banner | Form results | Success = green-soft banner, deep green text, auto-dismiss 6s; error = red banner, persists until fixed |

## State Patterns

| State | Surface | Treatment |
|---|---|---|
| Loading | Roster | 6 skeleton rows in table shape (shimmer off under reduced motion) |
| Empty roster | Roster | Card: "No members yet." + "Add the first member" primary + "Digitize a paper form" outline |
| No search match | Roster | "No members match “{term}”." + Clear filters outline |
| Empty queue | Submissions / Digitize | "Nothing waiting for review." one line, quiet |
| Error loading | Any fetch | Red banner + Retry outline; filters/page preserved |
| Unauthorized | Any app page | Existing 302 → /login, then return to the intended page after sign-in |
| Signature empty on save | Secretary forms | Field error "Draw the signature before saving." pad border flashes red; form does not submit |
| Upload rejected | Digitize | Existing validation copy, in error banner style |

## Interaction Primitives

- Click/tap: rows open, buttons act; no hover-only affordances (phones are primary).
- Enter submits forms; Esc closes the topmost dialog only.
- Filters apply on change; search applies on Enter or Clear.
- Touch targets ≥ 44px on phones (pager, eye toggle, nav).
- Banned: infinite scroll (pagination only), auto-save without confirm on destructive acts, emoji icons, hover-required actions, page-jumping toasts.

## Accessibility Floor

- All token pairs meet AA contrast (white on #006830 5.9:1; dark on gold 12+:1).
- Visible focus (2px green ring + offset) on every interactive element; Tab order follows reading order.
- Canvas pad has `aria-label="Signature pad"`; eye toggle labeled; table uses real `<table>` headers with `scope="col"`; live counts announced via `aria-live="polite"`.
- Signature drawing never hijacks page scroll outside the pad.

## Responsive & Platform

| Breakpoint | Behavior |
|---|---|
| ≥ 1024px | Container 1100px; full table; header nav horizontal |
| 720–1023px | Container pads in; table keeps columns; Contact truncates with full value in title |
| < 720px | Table rows become stacked cards; header wordmark may shorten to roundel + "CYO"; pager centers; all inputs full width |

## PDF Export

Server-rendered layout per [DESIGN.md — PDF Export Template](DESIGN.md#pdf-export-template): table form, repeating header row, nothing above 13pt, totals line, motto footer with page numbers. Same columns as the roster table plus Guardian and Activities.

## Key Flows

### Flow 1 — Monday register check (Efua, secretary, laptop)

1. Efua opens the app; the roster greets her: "**23 members**", newest first.
2. She pages 1 → 2; rows respond with the soft green hover; numbers stand in one column (tabular).
3. She types "kojo" — table narrows to 3, count line reads "3 members match".
4. **Climax:** one tap opens CYO-0019, its gold-pending past now a confirmed badge; the record, scan link, and her signature image are on one page.

Failure: network dies mid-page → red banner + Retry; her filter and page survive.

### Flow 2 — A parent signs up at home (Kwame, phone, evening)

1. Kwame opens the shared `/join` link — the same green header, no login, form A–H, **no signature field**.
2. He fills it and submits: "Submitted. The parish secretaries will review your form."
3. Efua sees the gold count chip tick to "2" in her header the next morning.
4. **Climax:** in review she confirms each field, picks **Young Apostles**, draws her signature on the pad, and Approves: "Saved. CYO-0024 is on the register." The gold chip drops to "1".

Failure: double-approve from two devices → today's 409 copy, in error banner style; no second number burned.

### Flow 3 — The drive pile (Efua, phone, sitting beside the forms)

1. Header → Digitize → **Take photo** (camera opens straight — shipped).
2. Photo uploads; the A–H fields open beside the scan; she types, picks the section, signs on the pad, confirms.
3. **Climax:** "Saved. CYO-0025 is on the register." — and the header count "24 members" is one higher the moment she opens Members.

## Inspiration & Anti-patterns

- **Lifted from shadcn:** token discipline, quiet borders, uppercase tracked table heads, one focus-ring style everywhere.
- **Lifted from a parish register:** the PDF and table should look like the paper book, tidied — not like a dashboard.
- **Rejected — emoji icons, gradients, dark mode (v1), infinite scroll, dashboard chart wallpaper:** a records office tool earns trust by being calm and exact.
