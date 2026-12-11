import type { H3Event } from 'h3'
import { db } from '../utils/db'
import { requireAuth } from '../utils/auth'
import { formatMembershipNumber } from '../utils/numbers'

interface MemberRow {
  id: number
  number: number
  full_name: string
  section: string
  member_phone: string | null
  guardian_phone: string | null
  deleted: boolean
}

/**
 * E01-REQ-05 / E01-REQ-06 / E01-REQ-07 — the member list with server-side
 * search and filters, ordered by number. Gated (INV-5).
 *
 * Query params:
 * - `q`        case-insensitive part of full_name/preferred_name, or digits
 *              contained in the digit-normalized member/guardian phone.
 * - `section`  exact section match.
 * - `activity` member has that activity (EXISTS on member_activities).
 * - `status`   'active' (default, deleted_at IS NULL) | 'deleted' (IS NOT NULL).
 * No matches is an empty 200 list, never an error (E01-REQ-15).
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const q = (getQueryValue(event, 'q') ?? '').trim()
  const section = (getQueryValue(event, 'section') ?? '').trim()
  const activity = (getQueryValue(event, 'activity') ?? '').trim()
  const status = (getQueryValue(event, 'status') ?? '').trim() || 'active'

  if (status !== 'active' && status !== 'deleted') {
    throw createError({ statusCode: 400, statusMessage: "status must be 'active' or 'deleted'", fatal: true })
  }

  const where: string[] = []
  const params: string[] = []
  const param = (v: string): string => {
    params.push(v)
    return `$${params.length}`
  }

  // Status: active list hides soft-deleted rows (S1); status=deleted shows them (S2).
  where.push(status === 'deleted' ? 'deleted_at IS NOT NULL' : 'deleted_at IS NULL')

  if (q !== '') {
    // Escape LIKE metacharacters so a typed %, _ or \ matches literally
    // (backslash is Postgres ILIKE's default escape character).
    const likeQ = q.replace(/[\\%_]/g, '\\$&')
    const name = param(`%${likeQ}%`)
    const digits = q.replace(/\D/g, '')
    if (digits !== '') {
      // Digit-normalized phone match: q's digits anywhere in either phone.
      // ::text keeps the operator unambiguous for the parameter ("~" is overloaded).
      const digitParam = param(digits)
      where.push(
        `(full_name ILIKE ${name} OR preferred_name ILIKE ${name}
          OR regexp_replace(COALESCE(member_phone, ''), '\\D', '', 'g') ~ ${digitParam}::text
          OR regexp_replace(COALESCE(guardian_phone, ''), '\\D', '', 'g') ~ ${digitParam}::text)`
      )
    } else {
      where.push(`(full_name ILIKE ${name} OR preferred_name ILIKE ${name})`)
    }
  }

  if (section !== '') where.push(`section = ${param(section)}`)

  if (activity !== '') {
    where.push(
      `EXISTS (SELECT 1 FROM member_activities ma
        JOIN activities a ON a.id = ma.activity_id
        WHERE ma.member_id = members.id AND a.name = ${param(activity)})`
    )
  }

  const rows = await db().unsafe<MemberRow[]>(
    `SELECT id, number, full_name, section, member_phone, guardian_phone,
            deleted_at IS NOT NULL AS deleted
     FROM members
     WHERE ${where.join(' AND ')}
     ORDER BY number`,
    params
  )

  return rows.map((m) => ({
    id: m.id,
    number: m.number,
    displayNumber: formatMembershipNumber(m.number),
    name: m.full_name,
    section: m.section,
    // Derived, never stored: neither member phone nor guardian phone usable.
    missingContact: !m.member_phone && !m.guardian_phone,
    // Soft-delete flag so the list can badge deleted rows (status=deleted).
    deleted: m.deleted
  }))
})

/** First value of a query param, tolerating repeated keys (first wins). */
function getQueryValue(event: H3Event, key: string): string | undefined {
  const raw = getQuery(event)[key]
  if (Array.isArray(raw)) return typeof raw[0] === 'string' ? raw[0] : undefined
  return typeof raw === 'string' ? raw : undefined
}
