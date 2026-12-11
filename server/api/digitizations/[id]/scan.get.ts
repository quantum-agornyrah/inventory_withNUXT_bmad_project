import { db } from '../../../utils/db'
import { requireAuth } from '../../../utils/auth'

/**
 * E02-REQ-07 / INV-5 — serve the original scan bytes with the stored MIME,
 * to a signed-in secretary only (401 otherwise). no-store: minors' photos
 * must not sit in shared caches.
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const rawId = getRouterParam(event, 'id')
  const id = Number(rawId)
  if (!Number.isInteger(id) || id <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Invalid digitization id', fatal: true })
  }

  const rows = await db().unsafe<{ scan: Buffer; scan_mime: string }[]>(
    'SELECT scan, scan_mime FROM digitizations WHERE id = $1',
    [id]
  )
  if (rows.length === 0) {
    throw createError({ statusCode: 404, statusMessage: 'Digitization not found', fatal: true })
  }

  setHeader(event, 'content-type', rows[0].scan_mime)
  setHeader(event, 'cache-control', 'private, no-store')
  return send(event, rows[0].scan)
})
