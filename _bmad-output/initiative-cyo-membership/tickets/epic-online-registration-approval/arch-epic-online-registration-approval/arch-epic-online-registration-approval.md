---
title: 'Online registration & approval — Epic Technical Design'
template: arch-epic
label: 'Epic Technical Design'
version: 1.1.0
category: delivery
description: 'Epic tech design against live code: story contracts, schemas, migrations and state flows.'
agents: [bmad-agent-architect]
status: final
created: '2026-12-11'
updated: '2026-12-11'
sources:
  - ../epic-online-registration-approval.md
  - ../../prd-cyo-membership/prd-cyo-membership.md
  - ../epic-paper-form-digitization/arch-epic-paper-form-digitization/arch-epic-paper-form-digitization.md
view: offer
mode: freeform
---

# Online registration & approval — Epic Technical Design

## Table of Contents

- [Context and inherited spine](#context-and-inherited-spine)
- [Codebase grounding](#codebase-grounding)
- [Story seam contracts](#story-seam-contracts)
- [Data schema and migrations](#data-schema-and-migrations)
- [Component and state flows](#component-and-state-flows)
- [AI and probabilistic boundaries](#ai-and-probabilistic-boundaries)
- [Invariants and decisions](#invariants-and-decisions)
- [Stack](#stack)
- [Spine impact and deferred](#spine-impact-and-deferred)
- [Open questions](#open-questions)

## Context and inherited spine

- Epic: [Online registration & approval](../epic-online-registration-approval.md) — owns CAP-4 (online registration and approval), drives `E03-REQ-01..13`, binds members-only access (`INV-1`), unique sequential numbers (`INV-3`), source of record (`INV-4`), sensitive data stays internal (`INV-5`), and moves KR-1.3 (submission to approved member) and KR-2.2 (number integrity).
- No parent `arch-spine` exists. The compact paradigm is the one the shipped E01/E02 code proves and the [E02 epic design](../epic-paper-form-digitization/arch-epic-paper-form-digitization/arch-epic-paper-form-digitization.md) states: one Nuxt 3 full-stack monolith (`app/` pages + Nitro `server/api/`), Postgres on Neon through `postgres.js`, HMAC-signed session cookies, Vercel hosting, $0 stack, and no third-party service that touches minors' data (PRD minors'-data risk line).
- Binding inherited decisions: one numbering path (`AD-2`) — only `createMemberInTx` allocates a number; pending work lives outside `members` (`AD-3`) — member-reading queries stay filter-free; scans inside Postgres (`AD-1`); extraction stays in version 2 (`AD-4`, out of scope here).
- Decided upstream, not reopened here: no applicant notification in v1 (PRD Later, OQ-5); rejected submissions are kept and secretaries-only (epic Note, 2026-12-11); no OCR or third-party services; stack fixed per AGENTS.md; the public form reuses `MemberForm.vue`'s field set (epic Note, no `ux-epic` pass).
- `E03-REQ-13` (the KR-1.3 timing run) is a post-deploy human step, the same shape as E02's KR-1.2 run.

## Codebase grounding

Live seams this epic builds on — all read in the repo (2026-12-11), shipped and smoke-verified by E01/E02 (`scripts/verify-*.sh`):

- `server/utils/registry.ts` — `createMemberInTx(tx, values)`: the ONE numbering path (`number_series FOR UPDATE` → INSERT member → activities → bump next), shared by `members.post.ts` and the digitization confirm. The E03 approve route calls it the same way (`E03-REQ-06`).
- `server/utils/validation.ts` — `validateMemberForm(body)`: the single shared A–H validator. Today it **requires `section`**; the public form must not ask for it (`E03-REQ-02`), so the validator needs a section-optional call (Story seam contracts).
- `server/api/digitizations/[id]/confirm.post.ts` — the transaction template approve mirrors: `SELECT … FOR UPDATE` on the source row → 409 when already decided → `createMemberInTx` → link `member_id` back. Lock order: source row before `number_series`.
- `server/utils/auth.ts` — `requireAuth(event)`; every API route calls it first. This epic adds exactly one route that must not (`E03-REQ-03`, the single `INV-1` exception).
- `app/plugins/auth.ts` — the SSR/client page gate: `route.path !== '/login'` is a hardcoded single-route allowlist. `/join` must be added to it; the gate never sees a public-page session.
- `app/components/MemberForm.vue` — all of A–H, an `initial` pre-fill prop, `submitLabel`, `setServerErrors`/`releaseBusy`. It has **no read-only mode and no section-hide**; it always renders the section radios and checks them client-side.
- `server/api/members/[id].get.ts` — resolves `digitizationId` for the detail page's "View scan" card (`INV-4` link-back pattern). The submission link-back (`E03-REQ-11`) is the sibling query.
- `server/api/members.get.ts` / `export.get.ts` — need no new submission-status filter, ever: unapproved work stays invisible structurally, the `AD-3` trick `E03-REQ-12` reuses.
- `server/db/migrations/` + `scripts/migrate.mjs` — name-ordered, tracked in `schema_migrations`; E03 adds `0003_submissions.sql`.
- `scripts/verify-e02-s1.sh` — the I/O-matrix verify-script pattern, rerun-safe with an EXIT trap; E03 follows it.
- Hosting facts (verified for E02, unchanged): Vercel caps request bodies at ~4.5 MB; serverless functions are stateless, so any rate limit needs shared state — Postgres is the only $0 store that has it.

## Story seam contracts

E03 v1 contracts (all server routes follow the shipped file-per-route pattern):

- `POST /api/join` — **the only unauthenticated API route**. JSON member-form body minus `section` → `201 {ok:true}` | `400 {data.errors}` | `429 {ok:false}`. Never stores without server-side validation; never serves stored data back (`INV-5`).
- `GET /api/submissions` — `requireAuth` → `{pending: [{id, submitted_at, full_name}], rejected: [{id, submitted_at, full_name}], approvedCount}` (the queue screen, `E03-REQ-04`).
- `GET /api/submissions/:id` — `requireAuth` → `{id, status, form_data, member_id, decided_at, submitted_at}` | `404` (the review screen's read, `E03-REQ-05`).
- `POST /api/submissions/:id/approve` — `requireAuth`; body = the full reviewed member-form JSON **including the secretary's section choice**, validated by `validateMemberForm` → `201 {ok, memberId, number, displayNumber}` | `400 {data.errors}` | `409 already-approved` | `404` | `401` (`E03-REQ-06/07/08/10`).
- `POST /api/submissions/:id/reject` — `requireAuth`; no body → `200 {ok:true, status:'rejected'}` | `409` (status is not `pending`) | `404` | `401` (`E03-REQ-09`).
- `validateMemberForm(body, opts?)` — gains an options parameter `{ requireSection?: boolean }`, default `true`. `/api/join` calls it with `requireSection: false`; approve and every member route keep the default. One validator stays; the rules cannot drift.
- `server/api/members/[id].get.ts` — adds `submissionId` (the sibling of the existing `digitizationId` query); the detail page gains a "View submission" card beside "View scan" (`E03-REQ-11`, `INV-4`).
- `app/plugins/auth.ts` — the allowlist becomes `['/login', '/join']`; every other page still fetches `/api/auth/me` and redirects (`INV-1`). `/join` fetches nothing on SSR, so the gate never needs a session there.
- No `contract.yaml`: no sibling epic or external client consumes these routes (E02 set the same precedent).

## Data schema and migrations

New migration `0003_submissions.sql`. A new table, not the `digitizations` pattern's table: `digitizations.scan` is `NOT NULL` — a row without a scan is not a digitization, and mixing sources would drag a `source` discriminator into every E02 query.

| Table `submissions` | Columns |
|---|---|
| identity | `id serial PK` |
| payload | `form_data jsonb NOT NULL` — the normalized `MemberFormValues` from `validateMemberForm` at submit time (no section), **written once, never rewritten** |
| state | `status text NOT NULL DEFAULT 'pending' CHECK IN (pending, approved, rejected)` |
| outcome | `member_id int NULL REFERENCES members(id)`, `decided_by int NULL REFERENCES secretaries(id)`, `decided_at timestamptz NULL` |
| intake | `submitted_at timestamptz NOT NULL DEFAULT now()`, `submitted_ip text NULL` (abuse guards only; secretaries-only like everything else) |
| indexes | UNIQUE `(member_id) WHERE member_id IS NOT NULL` — the DB-level one-member-per-submission guard (`E03-REQ-08`), sibling of `idx_digitizations_member`; `(submitted_at) WHERE status = 'pending'` — the queue; `(submitted_ip, submitted_at)` — the rate-limit window |

```mermaid
erDiagram
    secretaries ||--o{ submissions : "decided_by"
    submissions |o--o| members : "member_id (at approve)"
    digitizations |o--o| members : "member_id (at confirm)"
    members ||--o{ member_activities : ""
```

Contrast with `digitizations.form_data`: there the jsonb starts `{}` and is written at confirm; here `form_data` is the original record — the normalized `MemberFormValues` object the validator returned at submit, one stable shape for the review seed — and is never rewritten. Corrections a secretary makes at approve land in the `members` row, not in `form_data` — the link-back serves the applicant's submission (`INV-4`).

Rollback safety: `DROP TABLE submissions` loses only submissions; `members` and `number_series` are untouched. Pending and rejected rows have no `members` row to be found by, so `E03-REQ-12` holds structurally — list, search, and export stay filter-free (`AD-3` inherited).

## Component and state flows

```mermaid
stateDiagram-v2
    [*] --> Pending : POST /api/join → 201 (validated, honeypot clear, limits clear)
    Pending --> Pending : approve with invalid fields → 400 (nothing created, no number burned)
    Pending --> Approved : approve → createMemberInTx (next number, chosen section) + link member_id
    Pending --> Rejected : reject → status='rejected', decided_by, decided_at
    Rejected --> Approved : approve from rejected (E03-REQ-10) — same transaction as pending
    Approved --> Approved : re-approve → 409 (FOR UPDATE guard, E03-REQ-08, no second member)
    Rejected --> Rejected : reject again → 409 (status not pending)
    Approved --> [*] : member active, numbered, submission linked (INV-3, INV-4)
```

Failure-path facts: the approve transaction locks the `submissions` row BEFORE `number_series` — the same order as confirm, so double approvals serialize and the loser gets 409 with no number burned; `status = 'approved'` rows can never leave that state.

Screens (all reuse the shipped patterns; styling rides the deferred polish pass):

- `/join` (public) — `MemberForm.vue` with two new props: `hide-section` (skips the section radios and its client check — `E03-REQ-02`) and a cancel control that does not point at `/`. The page adds a honeypot input to the payload and shows a "a secretary will review it" receipt on success (no notification promise, v1 line held).
- `/submissions` (secretary) — the queue: pending list, rejected list, approved count — the `digitize/index.vue` shape.
- `/submissions/[id]` (secretary) — review: `MemberForm.vue` seeded from `form_data` via the existing `initial` prop, section EMPTY and secretary-assigned (the one field the applicant never filled, `E03-REQ-07`), Approve and Reject buttons beside it. Approve POSTs the reviewed payload; Reject POSTs nothing.
- `members/[id]` — "View submission" card when `submissionId` is present, beside the existing "View scan" card.

`MemberForm.vue` needs no read-only mode: review is the E02 pattern — an editable, pre-filled form whose submit runs the shared validator again server-side. The applicant's original survives untouched in `submissions.form_data`.

## AI and probabilistic boundaries

No probabilistic component in E03. Every stored byte is an applicant's or a secretary's keystroke; `AD-4` (E02) already keeps models out of v1.

## Invariants and decisions

AD ids continue above the sibling E02 doc's `AD-4`.

- **AD-5 — Exactly one public door:**
  - **Binds:** members-only access (`INV-1`), the epic's "only page not behind a secretary login" Done-when, sensitive data stays internal (`INV-5`).
  - **Prevents:** a second unauthenticated route creeping in unnoticed; the public form asking official-use fields (`E03-REQ-02`).
  - **Rule:** Keep `POST /api/join` and page `/join` the app's only unauthenticated surfaces. Add `/join` to the `app/plugins/auth.ts` allowlist. Every other API route calls `requireAuth` first. The public form never asks for the number or the section.
- **AD-6 — Submissions live in their own table; the payload is immutable:**
  - **Binds:** submission stays linked to the member it produced (`INV-4`, `E03-REQ-11`); unapproved submissions stay out of list, search, export (`E03-REQ-12`); rejection is kept (`E03-REQ-09`).
  - **Prevents:** a `source` discriminator polluting E02's queries; approve-time corrections silently overwriting the applicant's original.
  - **Rule:** Store online forms in new table `submissions`. Write `form_data` once at submit. Never rewrite `form_data`; approval writes only `status`, `member_id`, `decided_by`, `decided_at`.
  - **Why:** `digitizations` requires a scan; the submission payload is itself the source record — mutable-in-place would break `INV-4`.
- **AD-7 — Approve is the confirm transaction again, over `submissions`:**
  - **Binds:** one sequential series without reuse (`INV-3`, `KR-2.2`); approval creates the member through E01's registry (`E03-REQ-06`); one member per submission (`E03-REQ-08`); rejected can be approved (`E03-REQ-10`); one numbering path (`AD-2`, inherited).
  - **Prevents:** a second numbering path; a double-click or two-secretary race creating two members; approve drifting from the payload shape the review screen sends.
  - **Rule:** Approve validates the request body with `validateMemberForm` before opening the transaction, exactly like the shipped confirm; an already-approved submission with an invalid body gets 400. Then run one transaction: lock the `submissions` row `FOR UPDATE`. Return 409 when `status = 'approved'`. Call `createMemberInTx` with the reviewed values plus the secretary's section. Link `member_id` and set `status = 'approved'`. Approve accepts `pending` and `rejected`. The UNIQUE `(member_id)` index backstops the guard at the database.
- **AD-8 — Public intake is guarded without a third party:**
  - **Binds:** `E03-REQ-03` (anonymous submissions accepted); the $0 stack; the PRD minors'-data risk line (no third-party service sees the form); KR-1.3 Passable (guards must not slow a real applicant).
  - **Prevents:** a bot flooding the secretaries-only queue with junk rows carrying fabricated minors' data; CAPTCHA services reading applicant pages.
  - **Rule:** `/api/join` validates every payload with the shared `validateMemberForm`. The route alone also rejects any string field over 500 characters with 400 — the cap stays out of the shared validator so approve is not bound by it. A filled honeypot field gets a 201 and stores nothing. The route reads `submitted_ip` from the first hop of `x-forwarded-for`, trusted only behind the Vercel proxy — the same posture as `x-forwarded-proto` in `server/utils/auth.ts`. It returns 429 when the same `submitted_ip` submitted more than 5 times in the last hour, or when the app stored more than 100 submissions in the last 24 hours.
  - **Why:** Stateless serverless leaves Postgres as the only shared counter; real volume is tens per year, so boring guards sized to the drive are enough. Bots rotate IP addresses, so the per-IP limit is best-effort — the honeypot and the global 24-hour cap are the real flood backstop. Time-trap tokens were rejected (trivial to bypass, needs state or a cookie); CAPTCHA and cloud WAF rules were rejected (third parties on a page collecting minors' data, against the PRD line).
- **AD-9 — Review is the E02 pattern over a pre-filled `MemberForm.vue`:**
  - **Binds:** review shows every field (`E03-REQ-05`); the section is secretary-assigned (`E03-REQ-07`); KR-1.3 Passable — under 1 minute of secretary time; the no-`ux-epic` decision (the form reuses `MemberForm.vue`'s field set).
  - **Prevents:** a new read-only display component that drifts from the live form; approve and review disagreeing about the payload shape.
  - **Rule:** The review screen seeds `MemberForm.vue` from `form_data` through the existing `initial` prop, leaves section empty for the secretary, and submits the reviewed payload to approve. The server revalidates every field. No read-only component is built.

## Stack

No dependency is added by this epic — the abuse guards run on Postgres counts and the shared validator. Verified installed pins (re-checked from the E02 doc, same date 2026-12-11):

| Name | Version |
|---|---|
| nuxt | 3.21.11 |
| nitropack | 2.14.0 |
| h3 | 1.15.11 |
| pinia | 3.0.4 |
| postgres | 3.4.11 |
| pdfkit | 0.21.0 |
| typescript | 5.9.3 |
| Node.js | 22.23.5 |

## Spine impact and deferred

- No parent `arch-spine` exists — nothing to register. If the initiative ever grows a spine, `AD-1..4` (E02) and `AD-5..9` (this doc) inherit upward as-is.
- The "only INV-1 exception" fact should reach any future spine verbatim: the allowlist lives in one file, `app/plugins/auth.ts`, plus one server route file.
- Deferred to `bmad-build` (no architecture needed): exact prop names on `MemberForm.vue`, honeypot field naming, queue-page copy, the "Submissions" nav link, and the E03 verify script following `verify-e02-s1.sh`.
- Operator note on `AD-8`: the 100-per-24-hours cap is a code constant; if a real drive surge ever trips it and 429s live applicants, a developer raises the constant. Revisit it if actual submissions approach 50 per year.
- Story slicing belongs to the Product Owner (Sofia). The seams above group naturally: the public door + guard is one contract, the queue/review/approve tail is the other.

## Open questions

- **KR-1.3 timing run** (`E03-REQ-13`) — owner: the secretaries, on the deployed site right after shipping, 5 real approvals against the Passable/Good bands. Blocks nothing in the design; it accepts the epic.
