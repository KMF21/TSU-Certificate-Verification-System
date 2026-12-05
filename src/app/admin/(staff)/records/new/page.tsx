import { currentSection, requireRole } from '@/lib/admin/session'
import { loadReference } from '@/lib/admin/reference'
import { isSection, sessionOptions } from '@/lib/admin/roles'
import { PageHeader } from '@/components/admin/ui'
import { RecordForm } from '@/components/admin/record-form'
import { SectionChoice, SectionNote } from '@/components/admin/section-choice'

export const metadata = { title: 'Add a record' }

export default async function NewRecordPage({ searchParams }: { searchParams: Promise<{ section?: string }> }) {
  const { supabase, profile } = await requireRole(['admin', 'records_officer'])
  const sp = await searchParams
  const section = profile.section ?? (isSection(sp.section) ? sp.section : await currentSection(profile))

  if (!section) {
    return (
      <>
        <PageHeader title="Add a record" intro="Which kind of graduate are you adding?" />
        <SectionChoice basePath="/admin/records/new" verb="Add" />
      </>
    )
  }

  const reference = await loadReference(supabase, section)
  const other = section === 'undergraduate' ? 'postgraduate' : 'undergraduate'
  return (
    <>
      <PageHeader title="Add a record" intro="Enter one graduate at a time. For a whole list, use Bulk upload instead." />
      <SectionNote section={section} changeHref={profile.section ? undefined : `/admin/records/new?section=${other}`} />
      <RecordForm key={section} reference={reference} sessions={sessionOptions()} />
    </>
  )
}
