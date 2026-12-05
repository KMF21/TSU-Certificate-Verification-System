import Link from 'next/link'
import { notFound } from 'next/navigation'
import { ArrowLeft } from 'lucide-react'
import { requireRole } from '@/lib/admin/session'
import { loadReference } from '@/lib/admin/reference'
import { sectionOfLevel, sessionOptions, type ProgrammeLevel } from '@/lib/admin/roles'
import { PageHeader } from '@/components/admin/ui'
import { RecordForm } from '@/components/admin/record-form'

export const metadata = { title: 'Edit record' }

export default async function EditRecordPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params
  if (!/^[0-9a-f-]{36}$/i.test(id)) notFound()
  const { supabase } = await requireRole(['admin', 'records_officer'])
  const { data: r } = await supabase
    .from('graduates')
    .select('id, full_name, reg_number, programme_id, cgpa, class_id, remark, graduation_session, senate_approval_date, source, status, programmes(level)')
    .eq('id', id)
    .maybeSingle<{
      id: string; full_name: string; reg_number: string; programme_id: string; cgpa: number | null; class_id: string | null
      remark: string | null; graduation_session: string | null; senate_approval_date: string | null
      source: 'live' | 'legacy'; status: 'pending' | 'approved'; programmes: { level: ProgrammeLevel } | null
    }>()
  if (!r) notFound()
  // A record stays in its own section: the form offers only that section's programmes and classes.
  const reference = await loadReference(supabase, r.programmes ? sectionOfLevel(r.programmes.level) : null)
  return (
    <>
      <Link href={`/admin/records/${id}`} className="mb-4 inline-flex items-center gap-1.5 text-sm text-ink-muted hover:text-navy">
        <ArrowLeft className="h-4 w-4" aria-hidden /> Back to the record
      </Link>
      <PageHeader title={r.status === 'approved' ? 'Correct an approved record' : 'Edit record'} intro={`${r.full_name} · ${r.reg_number}`} />
      <RecordForm
        reference={reference}
        sessions={sessionOptions()}
        recordId={id}
        approved={r.status === 'approved'}
        initial={{
          full_name: r.full_name,
          reg_number: r.reg_number,
          programme_id: r.programme_id,
          cgpa: r.cgpa == null ? '' : Number(r.cgpa).toFixed(2),
          class_id: r.class_id ?? '',
          remark: r.remark ?? '',
          graduation_session: r.graduation_session ?? '',
          senate_approval_date: r.senate_approval_date ?? '',
          source: r.source,
        }}
      />
    </>
  )
}
