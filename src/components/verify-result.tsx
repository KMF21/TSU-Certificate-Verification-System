import { BadgeCheck, Clock3, Hourglass, Mail, SearchX, WifiOff } from 'lucide-react'
import clsx from 'clsx'
import { formatDay, LEVEL_TEXT, type CheckOutcome } from '@/lib/verify-types'

const REGISTRY = process.env.NEXT_PUBLIC_REGISTRY_EMAIL || 'registrar@tsuniversity.edu.ng'
const CPGS = process.env.NEXT_PUBLIC_CPGS_EMAIL || 'tsupgs@tsuniversity.edu.ng'

const LOOK = {
  verified: {
    word: 'Verified',
    line: 'Taraba State University awarded this degree. Compare the details below with the certificate.',
    icon: BadgeCheck,
    band: 'bg-status-valid-bg',
    ink: 'text-status-valid',
  },
  under_review: {
    word: 'Record under review',
    line: 'This graduate’s record is still being checked against the University’s files. Contact the University to confirm it.',
    icon: Hourglass,
    band: 'bg-status-superseded-bg',
    ink: 'text-status-superseded',
  },
  not_found: {
    word: 'Not found',
    line: 'No approved TSU record matches that matric number and surname.',
    icon: SearchX,
    band: 'bg-status-unknown-bg',
    ink: 'text-status-unknown',
  },
  rate_limited: {
    word: 'Too many checks',
    line: 'This connection has made too many checks in a short time. Wait a minute and try again.',
    icon: Clock3,
    band: 'bg-status-unknown-bg',
    ink: 'text-status-unknown',
  },
  unavailable: {
    word: 'Service unavailable',
    line: 'The register couldn’t be reached just now. Please try again shortly.',
    icon: WifiOff,
    band: 'bg-status-unknown-bg',
    ink: 'text-status-unknown',
  },
} as const

/** The answer to a public check. Used inside the check panel and on the /c/<code> page. */
export function VerifyResult({ outcome, size = 'compact' }: { outcome: CheckOutcome; size?: 'compact' | 'full' }) {
  const look = LOOK[outcome.result]
  const office =
    outcome.section === 'undergraduate'
      ? { name: 'the Registry (Academic Office)', email: REGISTRY }
      : { name: 'the College of Postgraduate Studies', email: CPGS }
  const Icon = look.icon
  const r = outcome.record
  const full = size === 'full'

  return (
    <article aria-live="polite" className={clsx('overflow-hidden rounded-card border border-line bg-white', full && 'shadow-lift')}>
      <header className={clsx('flex items-center gap-4', look.band, full ? 'px-6 py-6 sm:px-10' : 'px-5 py-4')}>
        <span className={clsx('inline-flex shrink-0 items-center justify-center rounded-full bg-white', look.ink, full ? 'h-14 w-14' : 'h-11 w-11')}>
          <Icon className={full ? 'h-7 w-7' : 'h-6 w-6'} aria-hidden strokeWidth={1.75} />
        </span>
        <div className="min-w-0">
          <p className={clsx('font-display font-semibold leading-tight', look.ink, full ? 'text-3xl' : 'text-xl')}>{look.word}</p>
          <p className={clsx('mt-1 leading-snug', look.ink, full ? 'text-[15px]' : 'text-[13px]')}>{look.line}</p>
        </div>
      </header>

      {r ? (
        <div className={full ? 'px-6 py-7 sm:px-10' : 'px-5 py-5'}>
          <p className="text-[13px] text-ink-muted">Taraba State University, Jalingo, certifies that</p>
          <h3 className={clsx('mt-1.5 font-semibold leading-tight text-navy', full ? 'text-[1.9rem]' : 'text-xl')}>{r.fullName}</h3>
          <p className={clsx('mt-2 leading-relaxed text-ink', full ? 'text-lg' : 'text-[15px]')}>
            was awarded <span className="font-semibold text-navy">{r.awardTitle} in {r.programme}</span>
            {r.classOfDegree ? (
              <>
                {' '}with <span className="font-semibold text-navy">{r.classOfDegree}</span>
              </>
            ) : null}
            {r.senateApprovalDate ? <>, approved by Senate on {formatDay(r.senateApprovalDate)}</> : null}.
          </p>
          <dl className={clsx('mt-5 grid border-t border-line text-[14px]', full && 'sm:grid-cols-2 sm:gap-x-8')}>
            <Fact term="Faculty" value={r.faculty} />
            <Fact term="Level" value={LEVEL_TEXT[r.level]} />
            <Fact term="Session of graduation" value={r.session} />
            <Fact term="Certificate serial number" value={r.certificateSerial} mono />
            {r.regMasked && <Fact term="Matric number (partly hidden)" value={r.regMasked} mono />}
          </dl>
        </div>
      ) : outcome.result === 'not_found' ? (
        <div className={clsx('space-y-2 text-[14px] leading-relaxed text-ink-muted', full ? 'px-6 py-7 sm:px-10' : 'px-5 py-4')}>
          <p>Check both entries against the certificate, including the slashes in the matric number, and try again.</p>
          <p>If they still don’t match, do not accept the certificate until the University confirms it.</p>
        </div>
      ) : outcome.result === 'under_review' ? (
        <div className={clsx('text-[14px]', full ? 'px-6 py-6 sm:px-10' : 'px-5 py-4')}>
          <a href={`mailto:${office.email}?subject=Certificate%20confirmation%20request`} className="inline-flex items-center gap-2 font-semibold text-navy underline-offset-2 hover:underline">
            <Mail className="h-4 w-4" aria-hidden /> Contact {office.name}
          </a>
          <p className="mt-1 text-[13px] text-ink-muted">{office.email}</p>
        </div>
      ) : null}

      <footer className={clsx('border-t border-line bg-canvas/60 text-[12px] text-ink-faint', full ? 'px-6 py-3 sm:px-10' : 'px-5 py-2.5')}>
        Checked {outcome.checkedAt} (WAT) against the official register.
      </footer>
    </article>
  )
}

function Fact({ term, value, mono }: { term: string; value: string | null; mono?: boolean }) {
  if (!value) return null
  return (
    <div className="flex justify-between gap-4 border-b border-line py-2.5">
      <dt className="text-ink-muted">{term}</dt>
      <dd className={clsx('text-right font-medium text-navy', mono && 'font-display tracking-wide')}>{value}</dd>
    </div>
  )
}
