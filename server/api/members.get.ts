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
}

/**
 * E01-REQ-05 — the member list: name, section and membership number for every
 * active member, plus the derived missing-contact flag. Gated (INV-5).
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const rows = await db().unsafe<MemberRow[]>(
    `SELECT id, number, full_name, section, member_phone, guardian_phone
     FROM members
     WHERE deleted_at IS NULL
     ORDER BY number`
  )

  return rows.map((m) => ({
    id: m.id,
    number: m.number,
    displayNumber: formatMembershipNumber(m.number),
    name: m.full_name,
    section: m.section,
    // Derived, never stored: neither member phone nor guardian phone usable.
    missingContact: !m.member_phone && !m.guardian_phone
  }))
})
