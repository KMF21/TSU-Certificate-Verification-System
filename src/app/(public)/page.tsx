import Image from 'next/image'
import Link from 'next/link'
import {
  BadgeCheck,
  Building2,
  Clock3,
  FileSearch,
  Globe2,
  Hourglass,
  Keyboard,
  Landmark,
  Mail,
  SearchX,
  ShieldCheck,
  UsersRound,
} from 'lucide-react'
import { VerifyPanel } from '@/components/verify-panel'

const HERO_IMAGE = 'https://www.tsuniversity.edu.ng/wp-content/uploads/2014/10/GIT_1325-min-1024x731.jpg'
const REGISTRAR_EMAIL = 'registrar@tsuniversity.edu.ng'

// Sample records from the staff area, offered as test searches until the register goes live.
const SAMPLE_CHECKS =
  process.env.SHOW_SAMPLE_CHECKS === 'false'
    ? []
    : [
        { reg: 'TSU/19/CSC/1045', surname: 'Musa', expect: 'Verified (undergraduate)' },
        { reg: 'TSU/PG/22/CS/0003', surname: 'Joseph', expect: 'Verified (postgraduate)' },
        { reg: 'TSU/12/PAD/0311', surname: 'Yusuf', expect: 'Under review (undergraduate)' },
        { reg: 'TSU/PG/19/HIS/0030', surname: 'Isa', expect: 'Under review (postgraduate)' },
        { reg: 'TSU/PG/19/EE/0016', surname: 'Tanko', expect: 'Not found (awaiting approval)' },
      ]

export default async function HomePage() {
  return (
    <>
      {/* Hero */}
      <section id="verify" className="relative isolate scroll-mt-[72px] overflow-hidden bg-navy">
        <Image src={HERO_IMAGE} alt="" fill priority sizes="100vw" className="-z-10 object-cover opacity-35" />
        <div className="absolute inset-0 -z-10 bg-gradient-to-r from-navy via-navy/90 to-navy/50" />

        <div className="shell grid items-center gap-12 py-14 lg:grid-cols-[1.05fr_1fr] lg:gap-16 lg:py-24">
          <div className="max-w-xl text-white">
            <p className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-[13px] text-white/85">
              <Landmark className="h-3.5 w-3.5" aria-hidden />
              An official service of the University Registry
            </p>
            <h1 className="mt-6 text-[2.5rem] font-semibold leading-[1.1] text-white sm:text-5xl lg:text-[3.5rem]">
              Is this a genuine Taraba State University certificate?
            </h1>
            <p className="mt-6 max-w-[34rem] text-lg leading-relaxed text-white/80">
              Enter the graduate&apos;s matric number and surname. If they match an approved record, you&apos;ll see the award exactly as
              the University holds it.
            </p>
            <div className="mt-8 flex flex-wrap gap-x-6 gap-y-3 text-sm">
              <Link href="#how-it-works" className="font-semibold text-white underline-offset-4 hover:underline">
                How verification works
              </Link>
              <Link href="#organisations" className="font-semibold text-white/75 underline-offset-4 hover:text-white hover:underline">
                Verifying for an organisation?
              </Link>
            </div>
          </div>

          <div className="w-full lg:max-w-[460px] lg:justify-self-end">
            <VerifyPanel examples={SAMPLE_CHECKS} />
          </div>
        </div>
      </section>

      {/* Trust strip */}
      <section aria-label="Why you can trust the result" className="bg-crimson text-white">
        <ul className="shell grid gap-4 py-5 text-sm sm:grid-cols-3 sm:gap-6">
          <TrustItem icon={<Landmark className="h-4 w-4" aria-hidden />}>Records come only from the TSU Registry</TrustItem>
          <TrustItem icon={<UsersRound className="h-4 w-4" aria-hidden />}>Every record is approved by two University officers</TrustItem>
          <TrustItem icon={<ShieldCheck className="h-4 w-4" aria-hidden />}>Checking is free and needs no account</TrustItem>
        </ul>
      </section>

      {/* How it works */}
      <section id="how-it-works" className="scroll-mt-[72px] py-20 lg:py-24">
        <div className="shell">
          <div className="max-w-2xl">
            <h2 className="text-3xl font-semibold sm:text-4xl">How a check works</h2>
            <p className="mt-4 text-lg leading-relaxed text-ink-muted">
              A photocopy can fake a seal or a signature. It can&apos;t add a graduate to the University&apos;s register.
            </p>
          </div>

          <ol className="mt-12 grid gap-6 md:grid-cols-3">
            <Step n={1} icon={<Keyboard className="h-5 w-5" aria-hidden />} title="Enter two details">
              Type the matric number and the surname from the certificate. Both must match the same record.
            </Step>
            <Step n={2} icon={<Landmark className="h-5 w-5" aria-hidden />} title="The register is searched">
              Only records entered by the University and approved by a second officer can be found.
            </Step>
            <Step n={3} icon={<FileSearch className="h-5 w-5" aria-hidden />} title="Compare with the paper">
              The official record opens. Check the name, programme, class and date against the certificate in front of you.
            </Step>
          </ol>
        </div>
      </section>

      {/* Status legend */}
      <section aria-labelledby="results-heading" className="border-y border-line bg-white py-20 lg:py-24">
        <div className="shell grid gap-12 lg:grid-cols-[1fr_1.4fr] lg:gap-16">
          <div>
            <h2 id="results-heading" className="text-3xl font-semibold sm:text-4xl">
              Clear results, each with one meaning
            </h2>
            <p className="mt-4 text-lg leading-relaxed text-ink-muted">
              Only &ldquo;Verified&rdquo; means the certificate stands. Anything else is a reason to pause and contact the University.
            </p>
          </div>
          <dl className="grid gap-4 sm:grid-cols-2">
            <Legend
              icon={<BadgeCheck className="h-5 w-5" aria-hidden />}
              tone="text-status-valid bg-status-valid-bg"
              term="Verified"
              detail="TSU awarded this certificate and it is in force."
            />
            <Legend
              icon={<Hourglass className="h-5 w-5" aria-hidden />}
              tone="text-status-superseded bg-status-superseded-bg"
              term="Record under review"
              detail="An older record is still being checked. Contact the Registry, or the College of Postgraduate Studies for postgraduate awards."
            />
            <Legend
              icon={<SearchX className="h-5 w-5" aria-hidden />}
              tone="text-status-unknown bg-status-unknown-bg"
              term="Not found"
              detail="No approved record matches. Check both entries, then contact the University."
            />
            <Legend
              icon={<Clock3 className="h-5 w-5" aria-hidden />}
              tone="text-status-unknown bg-status-unknown-bg"
              term="Too many checks"
              detail="Repeated guesses are paused for a minute to protect graduates' privacy."
            />
          </dl>
        </div>
      </section>

      {/* Organisations */}
      <section id="organisations" className="scroll-mt-[72px] py-20 lg:py-24">
        <div className="shell">
          <div className="max-w-2xl">
            <h2 className="text-3xl font-semibold sm:text-4xl">Verifying for an organisation</h2>
            <p className="mt-4 text-lg leading-relaxed text-ink-muted">
              Anyone can check a single certificate here. Organisations that need a formal letter for their files, or need to check many
              graduates at once, will use the verifier portal.
            </p>
          </div>

          <div className="mt-12 grid gap-6 md:grid-cols-3">
            <Audience icon={<Building2 className="h-5 w-5" aria-hidden />} title="Employers and recruiters">
              Confirm a candidate&apos;s degree, class and date of award before an offer.
            </Audience>
            <Audience icon={<Globe2 className="h-5 w-5" aria-hidden />} title="Embassies and evaluators">
              Credential evaluators such as WES can confirm awards without waiting on paper letters.
            </Audience>
            <Audience icon={<Landmark className="h-5 w-5" aria-hidden />} title="Government and NYSC">
              Check staff and corps members&apos; credentials in line with national verification rules.
            </Audience>
          </div>

          <div className="mt-8 flex flex-col gap-4 rounded-card border border-line bg-white p-6 sm:flex-row sm:items-center sm:justify-between">
            <p className="text-[15px] text-ink">
              The verifier portal, with signed letters and bulk checks, is coming soon. Until then, the Registry handles formal requests.
            </p>
            <a href={`mailto:${REGISTRAR_EMAIL}?subject=Certificate%20verification%20request`} className="btn-outline shrink-0">
              <Mail className="h-4 w-4" aria-hidden />
              Email the Registry
            </a>
          </div>
        </div>
      </section>

      {/* Help */}
      <section id="help" className="scroll-mt-[72px] border-t border-line bg-white py-20 lg:py-24">
        <div className="shell grid gap-12 lg:grid-cols-[1fr_1.4fr] lg:gap-16">
          <div>
            <h2 className="text-3xl font-semibold sm:text-4xl">Help</h2>
            <p className="mt-4 text-lg leading-relaxed text-ink-muted">Common problems, and what to do about them.</p>
          </div>
          <div className="divide-y divide-line border-y border-line">
            <Faq q="I get “Not found”">
              Check the matric number character by character, including the slashes, and type only the surname (family name). If it
              still isn&apos;t found, the record may not have been approved yet, or the certificate may not be genuine. Contact the University.
            </Faq>
            <Faq q="The record doesn't match the certificate">
              Treat the certificate as unverified. The record on this site is the University&apos;s official one. Report the mismatch to
              the Registry with a photo of the certificate.
            </Faq>
            <Faq q="It says “Record under review”">
              Older records are being added to the register and checked against the University&apos;s files. Until that is done, the
              Registry (for first degrees) or the College of Postgraduate Studies (for postgraduate awards) confirms them on request.
            </Faq>
            <Faq q="Is a graduate's personal information public?">
              No. A record appears only when both the matric number and the surname match, and only what is printed on the certificate is
              shown: never the CGPA. Nobody can search or list graduates by name.
            </Faq>
          </div>
        </div>
      </section>

      {/* Report */}
      <section className="bg-navy py-14">
        <div className="shell flex flex-col gap-6 md:flex-row md:items-center md:justify-between">
          <div className="max-w-xl">
            <h2 className="text-2xl font-semibold text-white">Suspect a forged TSU certificate?</h2>
            <p className="mt-2 text-white/75">Send the Registry a photo of the certificate and where it was presented. Reports are handled confidentially.</p>
          </div>
          <a href={`mailto:${REGISTRAR_EMAIL}?subject=Suspected%20forged%20certificate`} className="btn-primary shrink-0">
            Report a certificate
          </a>
        </div>
      </section>
    </>
  )
}

function TrustItem({ icon, children }: { icon: React.ReactNode; children: React.ReactNode }) {
  return (
    <li className="flex items-center gap-3">
      <span className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-white/15">{icon}</span>
      <span className="font-medium">{children}</span>
    </li>
  )
}

function Step({ n, icon, title, children }: { n: number; icon: React.ReactNode; title: string; children: React.ReactNode }) {
  return (
    <li className="card relative p-7">
      <div className="flex items-center justify-between">
        <span className="inline-flex h-11 w-11 items-center justify-center rounded-full bg-navy-50 text-navy">{icon}</span>
        <span className="font-display text-sm font-semibold text-ink-faint" aria-hidden>
          Step {n}
        </span>
      </div>
      <h3 className="mt-6 text-lg font-semibold">{title}</h3>
      <p className="mt-2 leading-relaxed text-ink-muted">{children}</p>
    </li>
  )
}

function Legend({ icon, tone, term, detail }: { icon: React.ReactNode; tone: string; term: string; detail: string }) {
  return (
    <div className="flex gap-4 rounded-card border border-line p-5">
      <span className={`inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-full ${tone}`}>{icon}</span>
      <div>
        <dt className="font-display font-semibold text-navy">{term}</dt>
        <dd className="mt-1 text-[15px] leading-relaxed text-ink-muted">{detail}</dd>
      </div>
    </div>
  )
}

function Audience({ icon, title, children }: { icon: React.ReactNode; title: string; children: React.ReactNode }) {
  return (
    <div className="card p-7">
      <span className="inline-flex h-11 w-11 items-center justify-center rounded-full bg-crimson-50 text-crimson">{icon}</span>
      <h3 className="mt-5 text-lg font-semibold">{title}</h3>
      <p className="mt-2 leading-relaxed text-ink-muted">{children}</p>
    </div>
  )
}

function Faq({ q, children }: { q: string; children: React.ReactNode }) {
  return (
    <details className="group py-5">
      <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-display text-[17px] font-semibold text-navy">
        {q}
        <span className="text-2xl font-normal leading-none text-ink-faint transition-transform group-open:rotate-45" aria-hidden>
          +
        </span>
      </summary>
      <p className="mt-3 max-w-[62ch] leading-relaxed text-ink-muted">{children}</p>
    </details>
  )
}
