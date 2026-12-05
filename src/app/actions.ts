'use server'

import { checkByRegAndSurname } from '@/lib/verify'
import type { CheckOutcome } from '@/lib/verify-types'

export interface CheckState {
  reg?: string
  surname?: string
  error?: string
  outcome?: CheckOutcome
}

/** Public check: the matric number and the surname must both match one approved record. */
export async function checkCertificate(_prev: CheckState, formData: FormData): Promise<CheckState> {
  const reg = String(formData.get('reg') ?? '').slice(0, 60)
  const surname = String(formData.get('surname') ?? '').slice(0, 80)
  if (formData.get('reset')) return {}
  if (!reg.trim() || !surname.trim()) {
    return { reg, surname, error: 'Enter both the matric number and the surname, exactly as they appear on the certificate.' }
  }
  if (!/^[A-Za-z0-9][A-Za-z0-9/\\.\s-]{2,59}$/.test(reg.trim())) {
    return { reg, surname, error: 'That doesn’t look like a TSU matric number. Use letters, numbers and slashes, for example TSU/PG/22/CS/0003.' }
  }
  const outcome = await checkByRegAndSurname(reg, surname)
  return { reg, surname, outcome }
}
