/** What a public check can return. Shared by the server lookups and the result card. */
export type PublicResult = 'verified' | 'under_review' | 'not_found' | 'rate_limited' | 'unavailable'

export interface VerifiedRecord {
  fullName: string
  programme: string
  awardTitle: string
  level: 'pgd' | 'masters' | 'phd' | 'undergraduate'
  faculty: string
  classOfDegree: string | null
  session: string | null
  senateApprovalDate: string | null
  certificateSerial: string | null
  /** Kept for the QR link underneath; not shown on screen. */
  verifyCode: string | null
  /** Matric number with the middle hidden, e.g. TSU/PG/22/••/••03. */
  regMasked: string | null
  isSample?: boolean
}

export interface CheckOutcome {
  result: PublicResult
  record?: VerifiedRecord
  /** For records under review: which office confirms them. */
  section?: 'undergraduate' | 'postgraduate'
  checkedAt: string
}

export const LEVEL_TEXT: Record<VerifiedRecord['level'], string> = {
  pgd: 'Postgraduate Diploma',
  masters: "Master's degree",
  phd: 'Doctorate',
  undergraduate: 'First degree',
}

/** Keeps the first three segments (TSU/PG/22) and the last two characters. */
export function maskReg(reg: string): string {
  const parts = reg.split('/')
  const keep = Math.min(3, Math.max(1, parts.length - 1))
  const rest = parts.slice(keep).join('/')
  if (!rest) return reg
  return `${parts.slice(0, keep).join('/')}/${rest.slice(0, -2).replace(/[^/]/g, '•')}${rest.slice(-2)}`
}

export function formatDay(iso: string | null): string | null {
  if (!iso) return null
  const [y, m, d] = iso.slice(0, 10).split('-').map(Number)
  const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
  return `${d} ${months[m - 1]} ${y}`
}
