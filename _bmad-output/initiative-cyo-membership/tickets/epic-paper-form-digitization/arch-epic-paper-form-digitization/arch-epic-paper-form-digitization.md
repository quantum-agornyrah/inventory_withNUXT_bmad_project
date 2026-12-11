---
title: 'Paper form digitization — Epic Technical Design'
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
  - ../epic-paper-form-digitization.md
  - ../epic-paper-form-digitization/tickets/tickets.toml
  - ../epic-paper-form-digitization/tickets/story-the-drive-digitized-plan.md
view: offer
mode: freeform
---

# Paper form digitization — Epic Technical Design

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


- Epic: [Paper form digitization](../epic-paper-form-digitization.md) — owns CAP-3 (paper-form digitization), drives `E02-REQ-01..10`, binds `INV-1..5`, moves OKR-1 (member management) and OKR-2 (trustworthy data).
- No parent `arch-spine` exists. The compact paradigm, inherited from the shipped E01/E02 code: one Nuxt 3 full-stack monolith (`app/` pages + Nitro `server/api/`), Postgres on Neon through `postgres.js`, HMAC-signed session cookies, Vercel serverless hosting, $0 stack, and no third-party service that touches member data (PRD minors'-data risk line).
- Story state: **S1 "The drive, digitized" (ticket 2.1) is built** — commit `f9612dc` — and covers `E02-REQ-01/03/04/05/06/07/08` in code; `E02-REQ-10` (the KR-1.2 timing run) is a post-deploy human task. **S2 "The form reads itself" (ticket 2.2) is deferred to version 2** by AD-4 below, settling OQ-2 (extraction approach) as "not in v1".

## Codebase grounding


Live seams this epic builds on — all shipped and smoke-verified (`scripts/verify-e02-s1.sh`, 38/38):

- `server/api/digitizations.post.ts` — upload: `requireAuth`, MIME allowlist (jpeg/png/webp), decoded bytes ≤ 4 MB, INSERT pending row, 201 `{id}`.
- `server/api/digitizations.get.ts` — pending queue + `confirmedCount` (the `E02-REQ-08` drive count).
- `server/api/digitizations/[id].get.ts` / `[id]/scan.get.ts` — review metadata; scan bytes with the stored MIME, `private, no-store`.
- `server/api/digitizations/[id]/confirm.post.ts` — shared `validateMemberForm`; one transaction: `SELECT … FOR UPDATE` on the digitization, 409 if confirmed, then create the member and link it back.
- `server/utils/registry.ts` — `createMemberInTx(tx, values)`: the ONE numbering path (`number_series FOR UPDATE` → INSERT member → activities → bump next), shared with `members.post.ts`.
- `server/utils/auth.ts` — `requireAuth(event)`; every route above calls it first (serves `INV-1` / `INV-5`).
- `app/pages/digitize/index.vue` — upload with in-browser canvas downscale (≤ 2000 px, JPEG 0.8 — keeps bodies under Vercel's ~4.5 MB cap), pending queue, confirmed count.
- `app/pages/digitize/[id].vue` — review: scan preview above the unchanged `app/components/MemberForm.vue` (sections A–H); confirm lands on the member page.
- `app/pages/members/[id]/index.vue` — "View scan" card when `digitizationId` is present (`INV-4` link-back).

## Story seam contracts


v1 contracts (shipped; a version-2 extraction module must build against these, not around them):

- `POST /api/digitizations` — multipart `scan` field → `201 {ok, id}` | `400 {data.errors.scan}` | `401`.
- `GET /api/digitizations` → `{pending: [{id, created_at}], confirmedCount: int}`.
- `GET /api/digitizations/:id` → `{id, scan_mime, form_data, member_id, confirmed_at, confirmed}`; `GET /api/digitizations/:id/scan` → image bytes with the stored MIME.
- `POST /api/digitizations/:id/confirm` — member-form JSON body (the `MemberForm.vue` payload, validated by `server/utils/validation.ts`) → `201 {ok, memberId, number, displayNumber}` | `400 {data.errors}` | `409 already-confirmed` | `401`.
- `POST /api/members` and the confirm route both call `createMemberInTx`; only that function touches `number_series`.

Version-2 seam, reserved and NOT built: extraction proposals pre-fill the review form from `GET /api/digitizations/:id` metadata extended with a `proposals` object; `form_data` (jsonb, written only at confirm in v1) becomes the draft holder; `E02-REQ-09` correction tracking diffs proposals against the confirmed payload. No table or route change is needed to add it.

## Data schema and migrations


Migration `0002_digitization.sql` (applied):

| Table `digitizations` | Columns |
|---|---|
| identity | `id serial PK` |
| scan | `scan bytea NOT NULL`, `scan_mime text CHECK IN (image/jpeg, image/png, image/webp)` |
| draft | `form_data jsonb NOT NULL DEFAULT '{}'` — written only at confirm in v1 |
| outcome | `member_id int NULL REFERENCES members(id)`, `confirmed_at timestamptz NULL`, `created_by int NULL REFERENCES secretaries(id)`, `created_at timestamptz NOT NULL DEFAULT now()` |
| indexes | UNIQUE `(member_id) WHERE member_id IS NOT NULL` (one member per confirm); `(created_at) WHERE confirmed_at IS NULL` (pending queue) |

```mermaid
erDiagram
    secretaries ||--o{ digitizations : "created_by"
    digitizations |o--o| members : "member_id (at confirm)"
    members ||--o{ member_activities : ""
```

Rollback safety: `DROP TABLE digitizations` loses only scan/draft data; `members` and `number_series` are untouched by design (pending digitizations never write to members — `E02-REQ-06` holds structurally, so list, search, and export queries stay filter-free).

## Component and state flows


```mermaid
stateDiagram-v2
    [*] --> Pending : upload (201, scan stored)
    Pending --> Pending : confirm with invalid fields → 400 (nothing created, no number burned)
    Pending --> Confirmed : valid confirm → createMemberInTx (next number) + link member_id
    Confirmed --> Confirmed : re-confirm → 409 (FOR UPDATE guard, no second member)
    Confirmed --> [*] : member is active, searchable, scan linked (INV-4)
```

Failure-path facts: the confirm transaction locks the digitization row BEFORE `number_series` (deadlock-safe, serializes double confirms); an invalid confirm creates nothing and burns no number; unauthenticated calls to any digitization route get 401.

## AI and probabilistic boundaries


v1 contains no probabilistic component: no OCR, no LLM, no model call. Every field the app stores is a secretary's keystroke.

If a version-2 extraction module opens (AD-4 gates), these boundaries bind it:

- Deterministic/probabilistic split: the model adapter returns `proposals` only; `validateMemberForm` gates every proposed value, and the secretary confirms in person — proposals never auto-confirm (`INV-2`).
- Capability tier: Azure Document Intelligence Read via a server-side adapter; F0 free tier = 500 pages/month, single page, ≤ 4 MB per document (verified against Microsoft's limits pages, 2026-12-11) — fits the downscaled single-page scans. Open-source handwriting models were rejected: TrOCR-class models reach only ≈ 64% word accuracy on real handwriting ([ScanPilot 2026 benchmark](https://scanpilot.ai/research/handwriting-ocr-benchmark)), which trips the epic's own 30% correction fallback.
- Data boundary: process-only transfer, nothing stored or logged by the vendor; scans never enter telemetry; adapter needs a per-form size cap, a request timeout, and a daily call cap.
- Eval gate before shipping: measure correction rate on real drive forms; ship pre-fill only below the 30% fallback threshold, else keep blank entry ([ADOPTED] epic counter-metric).

## Invariants and decisions

- **AD-1 — Scans live inside Postgres:**
  - **Binds:** scan stays linked to its member (`INV-4`), served only to signed-in secretaries (`INV-1`, `INV-5`), PRD minors'-data risk line.
  - **Prevents:** third-party storage of children's photos; serverless disk reliance.
  - **Rule:** Store every scan as `digitizations.scan` bytes in Neon. Serve scans only through an authenticated route with `private, no-store`.
  - [ADOPTED] shipped in 2.1.
- **AD-2 — One numbering path:**
  - **Binds:** one sequential number series without reuse (`INV-3`).
  - **Prevents:** the digitization confirm drifting from the add-member numbering.
  - **Rule:** Only `createMemberInTx` (server/utils/registry.ts) allocates a number. Every member-creating route calls it inside its transaction.
  - [ADOPTED] shipped in 2.1.
- **AD-3 — Pending lives outside members:**
  - **Binds:** unconfirmed digitization stays out of list, search, and export (`E02-REQ-06`); human-confirmed digitization (`INV-2`).
  - **Prevents:** new status filters leaking into the three member-reading queries.
  - **Rule:** Keep unconfirmed work in `digitizations`. Write to `members` only inside a confirm transaction.
  - [ADOPTED] shipped in 2.1.
- **AD-4 — Extraction deferred to version 2, triple-gated:**
  - **Binds:** `E02-REQ-02` / `E02-REQ-09` (deferred, not dropped); OKR-1 Good band (2 min, 80% pre-fill) is not chased in v1.
  - **Prevents:** OCR work inside v1; any transfer of scans to a third party before consent; chasing the Good band at bad accuracy.
  - **Rule:** Reopen ticket 2.2 only when ALL hold: (a) recorded KR-1.2 timings show manual entry is the bottleneck, (b) expected volume reaches ≥ 100 forms per year (user-confirmed 2026-12-11), (c) the parish gives explicit sign-off for process-only cloud OCR of member photos. Until then, ship drive digitization on the 2.1 blank-entry path.
  - **Why:** free-tier cloud OCR is cheap but crosses the minors'-data consent line; open-source handwriting accuracy (~64%) sits below the epic's 30% correction fallback; the whole drive is ~15 forms ≈ 75 minutes typed.
  - [ADOPTED] user decision, 2026-12-11 ("cut it out and focus on what we have now; the module could be added for version 2").

## Stack

No dependency was added by this epic. Verified installed pins (2026-12-11):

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

- No parent `arch-spine` exists — nothing to register. If the initiative ever grows a spine, AD-1..4 inherit upward as-is.
- Ticket 2.2 (`E02-REQ-02`, `E02-REQ-09`) moves out of v1 to a version-2 module per AD-4; the board change (re-slice / park) belongs to the Product Owner (Sofia), not to this document.
- Deferred to `bmad-build` (no architecture needed): any faster-entry form ticket (auto-age from date of birth, phone-keyboard inputs, sibling/guardian repeat) if the KR-1.2 timings show typing is slow.

## Open questions

- **KR-1.2 timing run** — owner: the secretaries, on the deployed site right after shipping. Feeds AD-4 gate (a) and accepts ticket 2.1.
- **Cloud-OCR consent line** — does sending a scan to a vendor for processing-only (read, return text, discard) count as "reaching a third-party service" for minors' data? Owner: the user with the priest/parish. It is the precondition for AD-4 gate (c); the answer decides whether version 2 has an OCR story at all.
