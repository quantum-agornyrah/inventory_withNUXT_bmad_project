import { db } from '../../utils/db'
import { requireAuth } from '../../utils/auth'

/**
 * E01-REQ-09 — soft delete: stamp `deleted_at` on an active member. The row,
 * its number and its activities are kept (INV-3 — the series stays gapless
 * with deleted members present); the member just leaves the active list.
 * Deleting an already-deleted (or unknown) member is a 404 — there is no
 * hard delete anywhere. Gated (INV-5).
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const rawId = getRouterParam(event, 'id')
  const id = Number(rawId)
  if (!Number.isInteger(id) || id <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Invalid member id', fatal: true })
  }

  const rows = await db().unsafe<{ id: number }[]>(
    'UPDATE members SET deleted_at = now() WHERE id = $1 AND deleted_at IS NULL RETURNING id',
    [id]
  )
  if (rows.length === 0) {
    throw createError({ statusCode: 404, statusMessage: 'Member not found', fatal: true })
  }

  return { ok: true, id: rows[0].id }
})
