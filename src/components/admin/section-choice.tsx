import Link from 'next/link'
import { GraduationCap, School } from 'lucide-react'
import type { Section } from '@/lib/admin/roles'

/** Asks which section to work in, for staff who can work in both. */
export function SectionChoice({ basePath, verb }: { basePath: string; verb: string }) {
  const options: { section: Section; title: string; detail: string; icon: typeof School }[] = [
    { section: 'undergraduate', title: 'Undergraduate', detail: 'First degrees: B.Sc., B.A., B.Ed., B.Agric., B.Eng. and others.', icon: School },
    { section: 'postgraduate', title: 'Postgraduate', detail: 'College of Postgraduate Studies: PGD, Masters, M.Phil. and PhD.', icon: GraduationCap },
  ]
  return (
    <div className="grid gap-4 sm:grid-cols-2">
      {options.map(({ section, title, detail, icon: Icon }) => (
        <Link key={section} href={`${basePath}?section=${section}`} className="card group p-6 transition-colors hover:border-navy/40">
          <span className="inline-flex h-11 w-11 items-center justify-center rounded-full bg-navy-50 text-navy">
            <Icon className="h-5 w-5" aria-hidden />
          </span>
          <p className="mt-4 font-display text-lg font-semibold text-navy group-hover:underline">
            {verb} {title.toLowerCase()} records
          </p>
          <p className="mt-1 text-sm text-ink-muted">{detail}</p>
        </Link>
      ))}
    </div>
  )
}

/** A small line under a page title saying which section the page works in. */
export function SectionNote({ section, changeHref }: { section: Section; changeHref?: string }) {
  return (
    <p className="-mt-3 mb-6 flex flex-wrap items-center gap-2 text-sm">
      <span className="rounded-full bg-navy px-3 py-1 text-xs font-semibold uppercase tracking-wide text-white">
        {section === 'undergraduate' ? 'Undergraduate' : 'Postgraduate'}
      </span>
      {changeHref && (
        <Link href={changeHref} className="text-navy underline-offset-2 hover:underline">
          Switch to {section === 'undergraduate' ? 'postgraduate' : 'undergraduate'}
        </Link>
      )}
    </p>
  )
}
