'use server'

import { cookies } from 'next/headers'
import { revalidatePath } from 'next/cache'
import { requireStaff, SECTION_COOKIE } from '@/lib/admin/session'
import { isSection } from '@/lib/admin/roles'

/** Switches the staff area between Undergraduate, Postgraduate and both. */
export async function setSectionAction(value: string) {
  const { profile } = await requireStaff()
  if (!profile || profile.section) return
  const jar = await cookies()
  if (isSection(value)) jar.set(SECTION_COOKIE, value, { path: '/admin', httpOnly: true, sameSite: 'lax', secure: true, maxAge: 60 * 60 * 24 * 365 })
  else jar.delete({ name: SECTION_COOKIE, path: '/admin' })
  revalidatePath('/admin', 'layout')
}
