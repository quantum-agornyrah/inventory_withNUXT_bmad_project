# Deployment runbook — CYO Membership (Vercel + Neon, per the OQ-3 decision)

The site runs on **Vercel Hobby** with a **Neon Free** Postgres database, and a
nightly `pg_dump` backup ships off-platform through GitHub Actions. Both hosts
are free at this scale. Nothing here needs paid tiers.

## Environment contract

The app reads exactly five variables. The **same names** live in the local
`.env` (untracked) and in Vercel — production values are pasted only into the
Neon/Vercel dashboards and the local `.env`; never commit or paste them
anywhere else.

| Variable | What it is |
| --- | --- |
| `DATABASE_URL` | Neon **pooled** connection string (host contains `-pooler`). The app uses this; PgBouncer transaction mode is supported (`prepare: false` in `server/utils/db.ts`). |
| `SESSION_SECRET` | Long random string HMAC-signing the session cookie. Generate one: `openssl rand -hex 32`. Use a *different* value than local dev. |
| `SECRETARY_1_NAME` / `SECRETARY_1_PASSWORD` | First secretary account (seeded by `npm run db:seed`). |
| `SECRETARY_2_NAME` / `SECRETARY_2_PASSWORD` | Second secretary account. |

Nitro auto-detects the Vercel platform at build time — do **not** pin
`nitro.preset` in `nuxt.config.ts`; local `npm run build` stays a node-server
build and Vercel swaps the preset itself.

## 1. Create the Neon database

1. Sign up at [neon.tech](https://neon.tech) (free tier) and create a project
   (region: whichever is closest, e.g. Frankfurt EU-central).
2. From **Dashboard → Connection details**, copy both strings:
   - **Pooled** (host ends in `-pooler.neon.tech`) → this is the app's `DATABASE_URL`.
   - **Direct** (no `-pooler`) → used from the laptop for migrations and seed
     only (`scripts/migrate.mjs` / `scripts/seed.mjs` open few, long
     connections that PgBouncer transaction mode dislikes).
3. In the **local** `.env`, keep `DATABASE_URL` pointed at local Postgres for
   development. For the one-off production setup run, pass the direct URL
   inline (do not overwrite the local value in `.env`):

   ```bash
   DATABASE_URL='<Neon DIRECT url>' npm run db:migrate
   DATABASE_URL='<Neon DIRECT url>' npm run db:seed
   ```

   A fresh Neon database is migrated **empty** — the six laptop demo members
   never reach production, and both secretaries sign in with the seeded
   accounts only.

## 2. Deploy on Vercel

1. Push this repository to GitHub and **Import** it in Vercel (framework
   preset: Nuxt; defaults otherwise fine).
2. In the project's **Settings → Environment Variables**, add the five
   variables above. `DATABASE_URL` = the **pooled** Neon URL (the one marked
   non-secret/"connection string" in Neon so Vercel injects it unquoted).
3. Deploy. HTTPS is automatic; Vercel sets `x-forwarded-proto`, which the app
   uses to mark the session cookie `Secure` (localhost dev over plain HTTP
   keeps working without any flag).
4. Do **not** enable Vercel Analytics or any third-party monitoring — member
   data must not touch analytics (PRD risk line).
5. **Delete any Vercel cron/job** suggestions — backups deliberately run in
   GitHub Actions, never in Vercel.

## 3. Post-deploy smoke checks

Run these against `https://<your-vercel-domain>` before handing over:

- [ ] Every page redirects to `/login` when signed out; `curl -i https://…/api/members` returns **401** (INV-1).
- [ ] Both secretaries sign in; the list page, add-member form, search/filters and edit/delete/restore behave exactly as on localhost (S1/S2 parity).
- [ ] `GET /api/numbers/check` reports `ok: true` — gapless series, and record its `statement` line as the KR-2.2 record.
- [ ] **Export PDF** downloads a real PDF with the golden header line.
- [ ] Browser devtools → Application → Cookies: `cyo_session` carries **Secure**.
- [ ] KR-1.1 timing: from a **phone on mobile data**, perform 5 real lookups
      (by name, by phone digits, with a section filter, with an activity
      filter, mixed) and record each time in the story ticket's Notes — the
      Good band is under 10 s each.
- [ ] In the repo's **Actions** tab, run **Nightly database backup** once via
      *Run workflow* and confirm the artifact downloads.

Record the KR-1.1 timings and the KR-2.2 statement line in the story ticket's
Notes section (they are acceptance evidence, not code).

## 4. Backups (GitHub Actions)

`.github/workflows/nightly-backup.yml` runs `pg_dump` every night at 02:30 UTC
in a `postgres:17-alpine` container and uploads the custom-format dump as a
GitHub Actions **artifact with 90-day rolling retention** (frozen decision of
2026-12-11; Google Drive remains a possible later addition).

Setup:

1. Repo → **Settings → Secrets and variables → Actions** → add
   `NEON_DATABASE_URL` = the Neon **direct** connection string.
2. A failed scheduled run emails the repo owner — the workflow doubles as the
   backup alarm. Check the Actions tab if you get nothing for a week.

## 5. Restore procedure

1. GitHub → Actions → latest **Nightly database backup** run → download the
   `cyo-membership-backup-*` artifact, unzip it to get
   `cyo-membership-backup.dump`.
2. Restore into a (re)created Neon database **from the laptop**, with the
   Postgres 17 client tools installed locally:

   ```bash
   # Neon must be migrated to the same schema first (fresh project → empty),
   # then:
   pg_restore --no-owner --dbname='<Neon DIRECT url>' cyo-membership-backup.dump
   ```

   If restoring onto a brand-new project, run
   `DATABASE_URL='<direct>' npm run db:migrate` first **only if** the dump is
   older than the current schema; the dump itself contains the schema, so for
   a truly empty database `pg_restore` alone suffices.
3. Verify with `npm run db:migrate` against the direct URL (idempotent — it
   should only skip), sign in, and open `/api/numbers/check`.

## 6. Local development (unchanged)

```bash
npm install
npm run db:migrate && npm run db:seed   # local Postgres via .env
npm run dev                              # http://localhost:3000
bash scripts/verify-s3.sh                # plus verify-s1.sh / verify-s2.sh
```
