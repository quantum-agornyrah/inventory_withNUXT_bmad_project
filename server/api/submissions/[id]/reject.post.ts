import { db } from '../../../utils/db'
import { requireAuth } from '../../../utils/auth'

/**
 * E03-REQ-09 — reject a pending submission: it is KEPT (rejected rows stay
 * secretaries-only and still openable, E03-REQ-10 may later approve it), with
 * decided_by/decided_at recorded. One transaction, row locked FOR UPDATE, so
 * a race with approve or a second reject serializes: only `pending` can be
 * rejected, anything else is 409. No body. Gated (INV-1).
 */
export default defineEventHandler(async (event) => {
  const secretary = await requireAuth(event)

  const rawId = getRouterParam(event, 'id')
  const id = Number(rawId)
  if (!Number.isInteger(id) || id <= 0) {
    throw createError({ statusCode: 400, statusMessage: 'Invalid submission id', fatal: true })
  }

  const sql = db()

  await sql.begin(async (tx) => {
    const [sub] = await tx.unsafe<{ id: number; status: string }[]>(
      'SELECT id, status FROM submissions WHERE id = $1 FOR UPDATE',
      [id]
    )
    if (!sub) {
      throw createError({ statusCode: 404, statusMessage: 'Submission not found', fatal: true })
    }
    if (sub.status !== 'pending') {
      throw createError({ statusCode: 409, statusMessage: 'Only pending submissions can be rejected', fatal: true })
    }

    await tx`
      UPDATE submissions
      SET status = 'rejected', decided_by = ${secretary.id}, decided_at = now()
      WHERE id = ${id}
    `
  })

  return { ok: true, status: 'rejected' }
})
