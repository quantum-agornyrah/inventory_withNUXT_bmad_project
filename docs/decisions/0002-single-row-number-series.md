# ADR-0002 — Gapless membership numbers via a single-row series with `FOR UPDATE`

- **Status:** accepted (recorded retroactively; ratified 2026-12-11)
- **Date:** decided `c9c504f..17bc2ba` (INV-3 implementation), generalized at `f9612dc` (Epic 2, AD-2), recorded 2026-12-11
- **Evidence:** `server/db/migrations/0001_init.sql`, `server/utils/registry.ts` (`createMemberInTx`), `/api/numbers/check`

## Context

INV-3 promises one sequential `CYO-NNNN` series with no reuse or reassignment — printed numbers on paper forms and PDFs are permanent artifacts. Member creation is transactional (member + activities + series advance), so the allocator must roll back with its member. Postgres sequences do not: a rolled-back insert still burns its value. Advisory locks pair with inserts awkwardly under a pooler.

## Decision

A single-row table `number_series (id integer PRIMARY KEY CHECK (id = 1), next integer NOT NULL CHECK (next >= 1))`. Every member insert — the "New member" form and the digitization confirm alike — runs `SELECT next … FOR UPDATE` inside its transaction, inserts with that number, and advances the series in the same transaction. `createMemberInTx` in `server/utils/registry.ts` is the only numbering path (arch-epic E02, AD-2). A read-only `/api/numbers/check` audits the invariant.

## Consequences

- Concurrent creates serialize on the series row (parish scale: irrelevant), and a failed insert costs no number; the Epic 2 confirm inherits this by calling the same function — confirmed by live concurrent-add checks (`verify-s1.sh`).
- The display format silently changes shape past member 9999 (`padStart` stops padding) — revisit near ~9 000 (Epic 1 retro R19).
- Nothing may rewind the series. The Epic 2 retro found the verify script doing exactly that (V4); the local-only guard (AI-E2-3) is the current defense.
- `/api/numbers/check` runs under READ COMMITTED as two statements and can misreport under concurrent adds (Epic 1 retro R7 / AI-6); the invariant holds — the audit endpoint needs the hardening, not the allocator.
