import type { H3Event } from 'h3'
import PDFDocument from 'pdfkit'
import { db } from '../../utils/db'
import { requireAuth } from '../../utils/auth'
import { formatMembershipNumber } from '../../utils/numbers'

interface ExportRow {
  number: number
  full_name: string
  section: string
  member_phone: string | null
  guardian_name: string | null
  guardian_relationship: string | null
  guardian_phone: string | null
  activities: string | null
}

/**
 * E01-REQ-13 — PDF export of the full active member list with contacts.
 * Gated (INV-1); renders only deleted_at IS NULL rows (INV-3: the export is
 * a read — it never touches the number series).
 *
 * Response: application/pdf, A4 portrait, attachment filename carrying the
 * date. An empty registry is a 200 with a "No members." line, not an error.
 */
export default defineEventHandler(async (event) => {
  await requireAuth(event)

  // Same active-rows shape as members.get.ts, plus the activity names.
  const rows = await db().unsafe<ExportRow[]>(
    `SELECT number, full_name, section, member_phone,
            guardian_name, guardian_relationship, guardian_phone,
            (SELECT string_agg(a.name, ', ' ORDER BY a.name)
               FROM member_activities ma
               JOIN activities a ON a.id = ma.activity_id
              WHERE ma.member_id = m.id) AS activities
     FROM members m
     WHERE deleted_at IS NULL
     ORDER BY number`
  )

  const date = new Date().toISOString().slice(0, 10)
  const pdf = await renderRosterPdf(rows, date)

  setHeader(event, 'content-type', 'application/pdf')
  setHeader(
    event,
    'content-disposition',
    `attachment; filename="cyo-member-list-${date}.pdf"`
  )
  return pdf
})

/** Golden header line, e.g. "CYO Membership List — generated 2026-12-11 — 42 members". */
function headerLine(count: number, date: string): string {
  if (count === 0) return `CYO Membership List — generated ${date}`
  return `CYO Membership List — generated ${date} — ${count} ${count === 1 ? 'member' : 'members'}`
}

function renderRosterPdf(rows: ExportRow[], date: string): Promise<Buffer> {
  const doc = new PDFDocument({
    size: 'A4',
    layout: 'portrait',
    margin: 42,
    info: { Title: 'CYO Membership List', Author: 'CYO Membership Registry' }
  })

  const chunks: Buffer[] = []
  const done = new Promise<Buffer>((resolve, reject) => {
    doc.on('data', (chunk: Buffer) => chunks.push(chunk))
    doc.on('end', () => resolve(Buffer.concat(chunks)))
    doc.on('error', reject)
  })

  doc.font('Helvetica-Bold').fontSize(14).text(headerLine(rows.length, date))
  doc.moveDown(0.4)

  if (rows.length === 0) {
    doc.font('Helvetica').fontSize(11).text('No members.')
  } else {
    doc.font('Helvetica').fontSize(9).fillColor('#5c6b5d').text(
      'St. John the Baptist Parish — Catholic Youth Organization, Akwaley, Kasoa'
    )
    doc.moveDown(0.8)
    doc.fillColor('#212121')

    rows.forEach((m, i) => {
      // One line per member: number, name, section, member phone.
      doc
        .font('Helvetica-Bold')
        .fontSize(10)
        .text(`${formatMembershipNumber(m.number)}  ${m.full_name}`, { lineBreak: false })
        .font('Helvetica')
        .fontSize(10)
        .text(`  ${m.section}  ·  Member phone: ${m.member_phone ?? '—'}`, {
          indent: 6,
          lineBreak: false
        })
      // Contact continuation: guardian name + relationship + phone, activities.
      // Wraps normally (no lineBreak: false) so long guardian/activities text
      // never overflows the page edge.
      const guardian = m.guardian_name
        ? `Guardian: ${m.guardian_name}${m.guardian_relationship ? ` (${m.guardian_relationship})` : ''}${
            m.guardian_phone ? ` — ${m.guardian_phone}` : ''
          }`
        : m.guardian_phone
          ? `Guardian phone: ${m.guardian_phone}`
          : 'Guardian: —'
      doc
        .font('Helvetica')
        .fontSize(9)
        .fillColor('#3d4a3e')
        .text(`  ${guardian}${m.activities ? `  ·  Activities: ${m.activities}` : ''}`, {
          indent: 6
        })
      if (i < rows.length - 1) doc.moveDown(0.45)
      doc.fillColor('#212121')
    })
  }

  doc.end()
  return done
}
