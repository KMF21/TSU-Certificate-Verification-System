import { currentSection, requireStaff } from '@/lib/admin/session'
import { SECTION_LABEL } from '@/lib/admin/roles'
import { loadReference } from '@/lib/admin/reference'
import { Notice, PageHeader } from '@/components/admin/ui'
import { ClassesEditor, ProgrammeList } from '@/components/admin/reference-panels'

export const metadata = { title: 'Programmes & classes' }

export default async function ReferencePage() {
  const { supabase, profile } = await requireStaff()
  if (!profile) return null
  const section = await currentSection(profile)
  const reference = await loadReference(supabase, section)
  const admin = profile.role === 'admin'
  const sample = reference.programmes.filter((p) => p.is_sample).length

  return (
    <>
      <PageHeader
        title={section ? `${SECTION_LABEL[section]} programmes & classes` : 'Programmes & classes'}
        intro="The lists that the entry form, bulk upload and filters choose from. Use the section switch in the menu to see one section."
      />
      {sample > 0 && (
        <div className="mb-6">
          <Notice tone="warn">
            {sample} of {reference.programmes.length} programmes are a sample: postgraduate from the CPGS 2025/2026 list, undergraduate inferred
            from the departments. They stay marked until the Academic Office and CPGS confirm the official lists.
          </Notice>
        </div>
      )}
      <div className="grid gap-6 xl:grid-cols-[1fr_380px]">
        <ProgrammeList reference={reference} admin={admin} />
        <ClassesEditor classes={reference.classes} admin={admin} defaultSection={section} />
      </div>
    </>
  )
}
