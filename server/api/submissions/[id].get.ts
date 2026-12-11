import { db } from '../../utils/db'
import { requireAuth } from '../../utils/auth'

/**
 * E03-REQ-05 — one submission for the review screen: every field the
 * applicant submitted (form_data, verbatim — the original record, AD-6),
 * its state and outcome. Gated (INV-1/INV-5): submission data is served to
 * signed-in secretaries only.
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const rawId = getRouterParam(event, 'id')
  const id = Number(rawId)
  if (!Number.isInteger(id) || id <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Invalid submission id', fatal: true })
  }

  const rows = await db().unsafe<Record<string, unknown>[]>(
    `SELECT id, status, form_data, member_id, decided_at, submitted_at
     FROM submissions WHERE id = $1`,
    [id]
  )
  if (rows.length === 0) {
    throw createError({ statusCode: 404, statusMessage: 'Submission not found', fatal: true })
  }

  return rows[0]
})
