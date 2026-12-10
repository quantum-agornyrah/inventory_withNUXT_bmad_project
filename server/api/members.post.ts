import { ACTIVITIES, SECTIONS, formatMembershipNumber } from '../utils/numbers'
import { db } from '../utils/db'
import { requireAuth } from '../utils/auth'

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/

interface ActivityRow {
  id: number
  name: string
}

/**
 * E01-REQ-02 / E01-REQ-03 / INV-3 — save the full registration form.
 * One transaction: lock the single number_series row (FOR UPDATE) so concurrent
 * saves take distinct consecutive numbers, insert the member with the next
 * number, link the activities, then advance the series.
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  const body = ((await readBody<Record<string, unknown>>(event).catch(() => null)) ??
    {}) as Record<string, unknown>

  const str = (v: unknown): string | null =>
    typeof v === 'string' && v.trim() !== '' ? v.trim() : null
  const bool = (v: unknown): boolean | null => (v === true || v === false ? v : null)

  const errors: Record<string, string> = {}

  const fullName = str(body.full_name)
  if (!fullName) errors.full_name = 'Full name is required.'

  const section = str(body.section)
  if (!section) {
    errors.section = 'Section is required.'
  } else if (!(SECTIONS as readonly string[]).includes(section)) {
    errors.section = 'Section must be one of the CYO age bands.'
  }

  const declaredBy = str(body.declared_by)
  if (!declaredBy) errors.declared_by = 'Declaration signature is required.'

  const dateOrNull = (v: unknown, field: string): string | null => {
    if (v === undefined || v === null || v === '') return null
    if (typeof v !== 'string' || !DATE_RE.test(v)) {
      errors[field] = 'Must be a date in YYYY-MM-DD form.'
      return null
    }
    // Reject impossible calendar dates (e.g. 2026-02-31) that DATE_RE alone lets through.
    const [y, m, d] = v.split('-').map(Number)
    const parsed = new Date(`${v}T00:00:00Z`)
    if (
      Number.isNaN(parsed.getTime()) ||
      parsed.getUTCFullYear() !== y ||
      parsed.getUTCMonth() + 1 !== m ||
      parsed.getUTCDate() !== d
    ) {
      errors[field] = 'Must be a real calendar date in YYYY-MM-DD form.'
      return null
    }
    return v
  }

  const dob = dateOrNull(body.dob, 'dob')
  const declarationDate = dateOrNull(body.declaration_date, 'declaration_date')

  let age: number | null = null
  if (body.age !== undefined && body.age !== null && body.age !== '') {
    age = Number(body.age)
    if (!Number.isInteger(age) || age <= 0 || age > 120) {
      errors.age = 'Age must be a whole number.'
      age = null
    }
  }

  const gender = body.gender === 'Male' || body.gender === 'Female' ? body.gender : null
  if (body.gender !== undefined && body.gender !== null && body.gender !== '' && !gender) {
    errors.gender = 'Gender must be Male or Female.'
  }

  const photoConsent =
    body.photo_consent === 'agree' || body.photo_consent === 'disagree' ? body.photo_consent : null
  if (body.photo_consent !== undefined && body.photo_consent !== null && body.photo_consent !== '' && !photoConsent) {
    errors.photo_consent = 'Photo consent must be agree or disagree.'
  }

  const activitiesIn: string[] = Array.isArray(body.activities)
    ? (body.activities as unknown[]).filter((a): a is string => typeof a === 'string')
    : []
  const unknownActivities = activitiesIn.filter((a) => !(ACTIVITIES as readonly string[]).includes(a))
  if (unknownActivities.length > 0) {
    errors.activities = 'Unknown activity selected.'
  }
  const otherText = str(body.other_text)
  if (activitiesIn.includes('Other') && !otherText) {
    errors.other_text = 'Enter the "Other" activity text.'
  }

  if (Object.keys(errors).length > 0) {
    throw createError({ statusCode: 400, statusMessage: 'Validation failed', data: { errors }, fatal: true })
  }

  const sql = db()

  const created = await sql.begin(async (tx) => {
    // INV-3 guard: lock the single series row for the whole transaction.
    const [series] = await tx.unsafe<{ next: number }[]>(
      'SELECT next FROM number_series WHERE id = 1 FOR UPDATE'
    )
    const number = series.next

    const [member] = await tx<{ id: number }[]>`
      INSERT INTO members (
         number,
         full_name, preferred_name, dob, age, gender, section, class_school, member_phone, home_address, ghana_post_address,
         guardian_name, guardian_relationship, guardian_phone, guardian_alt_phone, guardian_email,
         baptized, parish_of_baptism, first_holy_communion, confirmation,
         emergency_name, emergency_relationship, emergency_phone,
         medical_conditions, allergies, special_talent,
         photo_consent, declared_by, declaration_date
       ) VALUES (
         ${number},
         ${fullName}, ${str(body.preferred_name)}, ${dob}, ${age}, ${gender}, ${section},
         ${str(body.class_school)}, ${str(body.member_phone)}, ${str(body.home_address)}, ${str(body.ghana_post_address)},
         ${str(body.guardian_name)}, ${str(body.guardian_relationship)}, ${str(body.guardian_phone)},
         ${str(body.guardian_alt_phone)}, ${str(body.guardian_email)},
         ${bool(body.baptized)}, ${str(body.parish_of_baptism)}, ${bool(body.first_holy_communion)}, ${bool(body.confirmation)},
         ${str(body.emergency_name)}, ${str(body.emergency_relationship)}, ${str(body.emergency_phone)},
         ${str(body.medical_conditions)}, ${str(body.allergies)}, ${str(body.special_talent)},
         ${photoConsent}, ${declaredBy}, ${declarationDate}
       )
       RETURNING id`

    if (activitiesIn.length > 0) {
      const actRows = await tx<ActivityRow[]>`
        SELECT id, name FROM activities WHERE name = ANY(${activitiesIn}::text[])
      `
      for (const a of actRows) {
        await tx`
          INSERT INTO member_activities (member_id, activity_id, other_text)
          VALUES (${member.id}, ${a.id}, ${a.name === 'Other' ? otherText : null})
          ON CONFLICT (member_id, activity_id) DO NOTHING
        `
      }
    }

    await tx`UPDATE number_series SET next = next + 1 WHERE id = 1`
    return { id: member.id, number }
  })

  setResponseStatus(event, 201)
  return {
    ok: true,
    id: created.id,
    number: created.number,
    displayNumber: formatMembershipNumber(created.number)
  }
})
