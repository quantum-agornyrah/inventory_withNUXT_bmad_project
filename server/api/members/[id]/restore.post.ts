import { db } from '../../../utils/db'
import { requireAuth } from '../../../utils/auth'

/**
 * E01-REQ-10 — restore a soft-deleted member: clear `deleted_at` so the
 * member is back in the active list with its original number (INV-3 — a
 * number is never reissued, so restore just reuses what was always there).
 * Restoring an active (or unknown) member is a 404. Gated (INV-5).
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const rawId = getRouterParam(event, 'id')
  const id = Number(rawId)
  if (!Number.isInteger(id) || id <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Invalid member id', fatal: true })
  }

  const rows = await db().unsafe<{ id: number }[]>(
    'UPDATE members SET deleted_at = NULL WHERE id = $1 AND deleted_at IS NOT NULL RETURNING id',
    [id]
  )
  if (rows.length === 0) {
    throw createError({ statusCode: 404, statusMessage: 'Member not found', fatal: true })
  }

  return { ok: true, id: rows[0].id }
})
