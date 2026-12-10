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
    _sql = postgres(url, { max: 10 })
  }
  return _sql
}
