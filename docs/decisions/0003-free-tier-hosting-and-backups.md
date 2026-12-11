# ADR-0003 — Vercel Hobby + Neon Free with nightly pg_dump to GitHub artifacts

- **Status:** accepted (decided at Epic 1 S3; amended 2026-12-11 for photographs)
- **Date:** `fb77dfb` (OQ-3), `9bc2ea3` (frozen build decision), `d8ff690` (client 18 fix), amended 2026-12-11
- **Evidence:** `.github/workflows/nightly-backup.yml`, `docs/DEPLOYMENT.md`, Epic 1 retrospective R10/R2, Epic 2 retrospective V1

## Context

OQ-3 resolved as: hosting must not cost money. Vercel Hobby + Neon Free cover the parish workload at zero cost, and GitHub Actions gives a free schedule + artifact store. Neon's own point-in-time branch is a paid tier, so recovery had to be a `pg_dump` pipeline. Since Epic 2, the database contains **photographs of children's paper forms** (`digitizations.scan` bytea) — an interaction the original decision predated.

## Decision

Nightly (02:30 UTC) `pg_dump` (custom format) from a `postgres:18-alpine` container in a GitHub Actions workflow, uploaded as a repository artifact with 90-day retention; `workflow_dispatch` for manual drills (three green by Epic 1 acceptance). Restore is a documented manual runbook procedure.

**Amendment (2026-12-11, Epic 2 retro V1 — user decision):** the dump **excludes digitization table data** (`--exclude-table-data=public.digitizations`) so minors' photographs stay inside Neon and GitHub artifacts hold only the text registry, keeping AD-1's claim ("prevents third-party storage of children's photos") true. Implementation tracked as AI-E2-5, together with the matching AD-1 / `docs/DEPLOYMENT.md` §4–§5 updates.

## Consequences

- Disaster recovery loses photographs, keeps every member record; a confirmed member's scan link (`INV-4`) would dangle after a restore — accepted, because the paper original still exists, which is the premise of the digitization channel itself.
- Artifact storage now holds the full text registry (names, phones, medical fields) for 90 days: **repository read access equals registry PII.** Requires: private repository, workflow `permissions:` key, freshness alarm (AI-11); encryption remains a future option, not chosen.
- Client-version coupling is live: PG18 `pg_dump` output needs a ≥ 18 client to restore (the runbook said 17 — Epic 1 retro R2, fix AI-2).
- GitHub disables `schedule:` triggers on repos idle 60 days, silently: one scheduled run must be confirmed or an alarm shipped (AI-11).
