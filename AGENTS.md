<!-- bmad:context -->
<!-- Verified 2026-12-10 against 6d0bf4d. Managed by bmad-project-context; edits inside this block are replaced on refresh. Keep anything you want preserved outside the markers. -->

## inventory-withNUXT-webapplication

Inventory management web application. Nuxt 3 + TypeScript, Pinia for client state, Nitro server + Postgres as the data layer. Planning artifacts and tickets live in `_bmad-output/`.

## Policy

- Never push to `main` directly; open a PR.
- Never commit real secret values: `.env` holds them and stays untracked, `.env.example` lists variable names only.

## Where things are

- Planning artifacts and tickets: `_bmad-output/`

## Running and verifying

- Node 22 with npm. No commands exist yet — TODO: on the first refresh after `package.json` lands, verify and record the dev/build/test invocations and how to start Postgres locally.

<!-- /bmad:context -->
