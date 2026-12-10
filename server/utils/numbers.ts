/** CYO-NNNN display: the stored integer rendered as a 4-digit zero-padded number. */
export function formatMembershipNumber(n: number): string {
  return `CYO-${String(n).padStart(4, '0')}`
}

/** The form's three age-band sections, exactly as stored and shown. */
export const SECTIONS = [
  'Infant Jesus (6–11)',
  'Young Apostles (12–17)',
  'Christian Soldiers (18+)'
] as const

/** The form's fixed activity set; "Other" carries free text in the link row. */
export const ACTIVITIES = [
  'Choir',
  'Dancing',
  'Quiz',
  'Altar Serving',
  'Bible Study',
  'Marching / Drill',
  'Drama',
  'Sports',
  'Visits to the Sick & Charity',
  'Other'
] as const
