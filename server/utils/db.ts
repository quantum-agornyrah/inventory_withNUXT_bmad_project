import postgres from 'postgres'

let _sql: ReturnType<typeof postgres> | undefined

/**
 * Single pg pool for the whole server, built from DATABASE_URL.
 * Created lazily so scripts that only import helpers never need a DB.
 */
export function db(): ReturnType<typeof postgres> {
  if (!_sql) {
    const url = process.env.DATABASE_URL
    if (!url) {
      throw createError({
        statusCode: 500,
        statusMessage: 'Server is missing DATABASE_URL',
        fatal: true
      })
    }
    // Neon's pooled connection string goes through PgBouncer in transaction
    // mode, which rejects prepared statements — hence prepare: false (set
    // unconditionally: one code path for local + production). Small pool fits
    // both the Neon free tier and local Postgres.
    _sql = postgres(url, { max: 3, prepare: false })
  }
  return _sql
}
