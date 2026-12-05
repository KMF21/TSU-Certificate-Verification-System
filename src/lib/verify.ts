import 'server-only'
import { createHash } from 'node:crypto'
import { headers } from 'next/headers'
import { createServiceClient, hasServiceRole } from './supabase/service'
import { maskReg, type CheckOutcome, type PublicResult, type VerifiedRecord } from './verify-types'

/**
 * Public checks against the graduation register.
 *
 * Both go through restricted database functions (lookup_by_reg_and_surname, lookup_by_code)
 * that only the server can call. They return nothing beyond what the certificate shows,
 * never CGPA, and enforce the per-connection limit (10 a minute, 100 a day).
 */

interface Row {
  result: PublicResult
  full_name: string | null
  programme: string | null
  award_title: string | null
  level: VerifiedRecord['level'] | null
  faculty: string | null
  class_of_degree: string | null
  graduation_session: string | null
  senate_approval_date: string | null
  certificate_serial: string | null
  verify_code: string | null
}

const now = () =>
  new Intl.DateTimeFormat('en-GB', { dateStyle: 'long', timeStyle: 'short', timeZone: 'Africa/Lagos' }).format(new Date())

async function caller() {
  const h = await headers()
  const ip = (h.get('x-forwarded-for') ?? h.get('x-real-ip') ?? '').split(',')[0].trim() || 'unknown'
  const salt = process.env.VERIFY_LOG_SALT ?? 'tsu-verify'
  return {
    p_ip_hash: createHash('sha256').update(`${salt}:${ip}`).digest('hex').slice(0, 32),
    p_country: h.get('x-vercel-ip-country')?.slice(0, 2) ?? null,
    p_user_agent: h.get('user-agent')?.slice(0, 200) ?? null,
  }
}

function toOutcome(row: Row | undefined, reg: string | null): CheckOutcome {
  const checkedAt = now()
  if (!row) return { result: 'not_found', checkedAt }
  if (row.result !== 'verified' || !row.full_name) {
    const section = row.level ? (row.level === 'undergraduate' ? 'undergraduate' : 'postgraduate') : undefined
    return { result: row.result, checkedAt, ...(row.result === 'under_review' && section ? { section } : {}) }
  }
  return {
    result: 'verified',
    checkedAt,
    record: {
      fullName: row.full_name,
      programme: row.programme ?? '',
      awardTitle: row.award_title ?? '',
      level: row.level ?? 'masters',
      faculty: row.faculty ?? '',
      classOfDegree: row.class_of_degree,
      session: row.graduation_session,
      senateApprovalDate: row.senate_approval_date,
      certificateSerial: row.certificate_serial,
      verifyCode: row.verify_code,
      regMasked: reg ? maskReg(reg) : null,
    },
  }
}

export const normaliseReg = (s: string) => s.replace(/\\/g, '/').replace(/\s+/g, '').toUpperCase()

export async function checkByRegAndSurname(reg: string, surname: string): Promise<CheckOutcome> {
  if (!hasServiceRole()) return { result: 'unavailable', checkedAt: now() }
  const { data, error } = await createServiceClient().rpc('lookup_by_reg_and_surname', {
    p_reg: normaliseReg(reg),
    p_surname: surname.trim(),
    ...(await caller()),
  })
  if (error) {
    console.error('lookup_by_reg_and_surname failed', error.message)
    return { result: 'unavailable', checkedAt: now() }
  }
  return toOutcome((data as Row[] | null)?.[0], normaliseReg(reg))
}

/** The QR / link route underneath: /c/<code>. Not offered on screen for now. */
export async function checkByCode(code: string): Promise<CheckOutcome> {
  if (!/^[a-z2-9]{16}$/.test(code)) return { result: 'not_found', checkedAt: now() }
  if (!hasServiceRole()) return { result: 'unavailable', checkedAt: now() }
  const { data, error } = await createServiceClient().rpc('lookup_by_code', { p_code: code, ...(await caller()) })
  if (error) {
    console.error('lookup_by_code failed', error.message)
    return { result: 'unavailable', checkedAt: now() }
  }
  return toOutcome((data as Row[] | null)?.[0], null)
}
