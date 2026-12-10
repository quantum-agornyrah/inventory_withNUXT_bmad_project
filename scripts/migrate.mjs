// Applies server/db/migrations/*.sql in name order, tracking applied files
// in schema_migrations. Idempotent: rerunning skips what is already applied.
import { readFileSync, readdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import postgres from 'postgres'
import { loadEnv } from './lib/env.mjs'

const env = loadEnv()
const url = env.DATABASE_URL
if (!url) {
  console.error('DATABASE_URL is not set. Copy .env.example to .env and fill it in.')
  process.exit(1)
}

const sql = postgres(url, { max: 1, notice: () => {} })
const dir = join(dirname(fileURLToPath(import.meta.url)), '..', 'server', 'db', 'migrations')

try {
  await sql`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      name       text PRIMARY KEY,
      applied_at timestamptz NOT NULL DEFAULT now()
    )
  `

  const applied = new Set(
    (await sql`SELECT name FROM schema_migrations`).map((r) => r.name)
  )

  const files = readdirSync(dir)
    .filter((f) => f.endsWith('.sql'))
    .sort()

  for (const file of files) {
    if (applied.has(file)) {
      console.log(`skip    ${file} (already applied)`)
      continue
    }
    const body = readFileSync(join(dir, file), 'utf8')
    await sql.begin(async (tx) => {
      await tx.unsafe(body)
      await tx`INSERT INTO schema_migrations (name) VALUES (${file})`
    })
    console.log(`applied ${file}`)
  }

  console.log('migrations complete')
} finally {
  await sql.end()
}
