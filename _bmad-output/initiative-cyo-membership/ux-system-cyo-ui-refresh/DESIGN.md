---
name: CYO Membership — UI System Refresh
status: final
sources:
  - ../../../prd-cyo-membership/prd-cyo-membership.md
  - imports/CYO-Logo__1_-removebg-preview.png
updated: 2026-12-11
colors:
  # Brand green sampled from the official CYO roundel (#006830).
  primary: '#006830'
  primary-foreground: '#FFFFFF'
  primary-deep: '#0C3B21'      # headings, brand wordmark
  primary-soft: '#E8F3EA'      # selected/hover surfaces, badge fills
  accent: '#F0B429'            # gold — highlight role only (see Colors)
  accent-foreground: '#231A00' # text ON gold, never gold text on white
  background: '#F6F8F6'
  card: '#FFFFFF'
  foreground: '#1C2B21'
  muted-foreground: '#56655A'
  border: '#D9E4DB'
  ring: '#006830'
  destructive: '#B3261E'
  destructive-foreground: '#FFFFFF'
typography:
  # System stack only — no font CDNs (offline-capable, no third-party requests
  # from pages holding minors' data). Tabular numerals wherever digits align.
  body:
    fontFamily: "'Segoe UI', system-ui, -apple-system, Roboto, 'Helvetica Neue', sans-serif"
    fontSize: 15px
    lineHeight: '1.5'
  heading:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 20px
    fontWeight: '700'
    color: '{colors.primary-deep}'
  section-title:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 16px
    fontWeight: '600'
    color: '{colors.primary-deep}'
  table-head:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 11.5px
    fontWeight: '700'
    letterSpacing: '0.04em'
    textCase: 'uppercase'
    color: '{colors.primary-deep}'
  table-cell:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 13.5px
    fontVariantNumeric: 'tabular-nums'
    color: '{colors.foreground}'
  label:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 12.5px
    fontWeight: '600'
    color: '{colors.primary-deep}'
  caption:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 12.5px
    color: '{colors.muted-foreground}'
rounded:
  sm: 6px
  md: 8px
  lg: 12px
spacing:
  # 4-based; card padding 16 (24 on lg), page container max 1100px.
  unit: 4px
  card-padding: 16px
  container-max: 1100px
components:
  header:
    background: '{colors.primary}'
    foreground: '{colors.primary-foreground}'
    logoSlot: '40px roundel on white chip ({colors.card}), radius {rounded.lg}'
    wordmark: '16px/700 {colors.primary-foreground}'
  button-primary:
    background: '{colors.primary}'
    foreground: '{colors.primary-foreground}'
    radius: '{rounded.md}'
  button-outline:
    background: '{colors.card}'
    foreground: '{colors.primary-deep}'
    border: '{colors.border}'
    radius: '{rounded.md}'
  table-head-row:
    background: '{colors.primary-soft}'
    foreground: '{typography.table-head.color}'
  pagination:
    foreground: '{colors.muted-foreground}'
    activePage: '{colors.primary} fill, {colors.primary-foreground} text, {rounded.sm}'
  badge-pending:
    background: '{colors.accent}'
    foreground: '{colors.accent-foreground}'
  badge-confirmed:
    background: '{colors.primary-soft}'
    foreground: '{colors.primary-deep}'
  input:
    border: '{colors.border}'
    focusRing: '2px {colors.ring}, offset 2px'
    radius: '{rounded.md}'
  signature-pad:
    background: '{colors.card}'
    border: '1px dashed {colors.border}'
    radius: '{rounded.md}'
    hintLine: 'dotted {colors.muted-foreground}, "Sign here" caption left, "✕" right'
---

# CYO Membership — DESIGN.md

## Brand & Style

The membership office of a Ghanaian parish CYO, digitized. The tone is **church-register sober, not startup playful**: white paper on a green desk. The official roundel (green #006830 with white C·Y·O letters) sets both brand colors — green leads, white rests, and a single **gold** borrowed from the national/altar palette marks what deserves attention. Depth is quiet: hairline borders, one elevation level, no gradients.

Posture: **shadcn-style discipline without the framework requirement** — a token layer (`Raw → Semantic → Component`), a small component vocabulary, every color in the app resolving to a token named here. This refresh re-skins the existing Nuxt CSS in that shape; it does not demand Tailwind.

## Colors

- **CYO Green `#006830`** (sampled from the logo) — primary. Header, primary buttons, active nav underline, links, focus rings, number badges. White-on-green passes AA (5.9:1).
- **Deep Green `#0C3B21`** — brand text: page headings, table heads, labels.
- **Green Soft `#E8F3EA`** — quiet fill: selected/hover rows, confirmed badges, success banners, table header row.
- **Gold `#F0B429`** — the *attention* role, used sparingly: pending-review badges, the queue count chip, active-tab underline on the green header, "new" moments. **Never body text on white** (fails contrast); always dark text on gold fills. At most ~5% of any screen.
- **Neutrals** — page `#F6F8F6`, card `#FFFFFF`, ink `#1C2B21`, muted `#56655A`, border `#D9E4DB`.
- **Destructive `#B3261E`** — delete/reject only.

Avoid: gradient surfaces, more than one accent, gold text on white, green-on-green text, emoji as icons (inline SVG icons only, lucide vocabulary).

## Logo Rule

The roundel's letters are transparent, so the logo **sits only on white/light chips** — in the header it lives on a 40px white rounded chip; on the login card and PDF header it may sit directly on white. Never on green, never on photos, never recolored. Minimum 32px. Favicon: same file at 64px.

## Typography

System stack (Segoe UI / system-ui) — no CDN fonts. Ramp: page heading 20/700 deep green; section title 16/600; body 15; table cells 13.5 with **tabular numerals** (numbers align in columns); table heads 11.5 uppercase tracked; labels 12.5/600; captions 12.5 muted. Two weights of emphasis, maximum — this is a register, not a poster.

## Layout & Spacing

4-based spacing; cards pad 16 (24 at `lg`); container max 1100px. The app header is the only persistent chrome (logo + wordmark left; nav center/right; signed-in secretary + sign-out right). Content pages are single-column cards; the roster card holds the whole table pattern.

## Elevation & Shapes

Radius 8 default (`sm` 6 inputs/badges as pills where noted). Rest = border + white; hover on interactive rows = `primary-soft` fill, no shadow lift. Popovers/dialogs get one soft shadow. No elevation ladder.

## Components

Visual delta over the current CSS (behavior lives in [EXPERIENCE.md](EXPERIENCE.md)):

- **App header** — green bar; white logo chip + "CYO Membership" wordmark; nav items (Members · Digitize · Submissions) as 14px/600 on green, active = white text + **gold underline** (3px, 8px offset); pending submissions count in a gold chip.
- **Data table** — head row `primary-soft` with uppercase deep-green heads; body 13.5 tabular; row hover `primary-soft`; row height 48; number column renders `CYO-NNNN` in a soft pill; below the table a pagination bar ("1–20 of 23" left; ‹ 1 2 3 › right, active page green-filled).
- **Total count** — "23 members" caption beside the page title, deep green 600.
- **Badges/pills** — pending = gold fill/dark text; confirmed/approved = `primary-soft`/deep green; rejected & deleted = red-outline/gray per existing semantics; section chip = `primary-soft`.
- **Inputs** — white, border, radius 8, focus = 2px green ring + offset; labels above; **password eye** = ghost icon button inside the field's right edge (open/closed eye SVG, `aria-label` toggles).
- **Signature pad** — white card, dashed border, dotted signing line with "Sign here" caption; ~180px tall, full width; Clear (ghost) bottom-left; stroke ink `#0C3B21`.
- **Buttons** — primary green (radius 8, 14/600); outline = white/border/deep-green text; destructive = red only for delete/reject confirmations; loading state keeps width, label swaps ("Saving…").
- **Login card** — white card centered in a quiet `background` page over a large soft green roundel watermark (the logo at 12% opacity, decorative); form rows flex, error above button, motto as caption below.

## PDF Export Template (server-rendered)

A4 portrait, 40pt margins. Header: logo 36pt left; "CYO Membership List" 13pt Helvetica-Bold deep green; sub-line "{parish} · Generated {date} · {N} members" 8.5pt muted. Table: heads 9pt bold white on CYO green — `No. · Name · Section · Phone · Guardian · Activities`; body 8.5–9pt, row separators 0.5pt `#D9E4DB`, alternate rows `#F6F8F6`; header repeats every page; last line "Total: N members" 9pt bold. Footer each page: "For God and Ghana · Thanks Be to God" 7.5pt centered muted + right-aligned page `{i}/{n}`. Nothing above 13pt; the export must read like a clean register page.

## Do's and Don'ts

| Do | Don't |
|---|---|
| Green dominant, white resting, gold under 5% | Gold backgrounds for whole sections or gold body text |
| Roundel on white chip only | Roundel on green or photos (letters vanish) |
| Tabular numerals in every number column | Proportional digits that jitter in tables |
| SVG icons (lucide vocabulary) | Emoji as interface icons |
| One elevation, hairline borders | Shadows stacked, glassmorphism, gradients |
| Same header on every page, active tab gold-underlined | Per-page bespoke headers |
