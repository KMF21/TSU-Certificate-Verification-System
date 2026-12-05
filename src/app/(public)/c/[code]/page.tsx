import type { Metadata } from 'next'
import Link from 'next/link'
import { Mail, ShieldCheck } from 'lucide-react'
import { checkByCode } from '@/lib/verify'
import { UNIVERSITY } from '@/lib/site'
import { VerifyResult } from '@/components/verify-result'
import { PrintButton } from '@/components/print-button'

export const dynamic = 'force-dynamic'

export const metadata: Metadata = {
  title: 'Verification result',
  robots: { index: false, follow: false },
  referrer: 'no-referrer',
}

/**
 * The link a certificate's QR code points to. QR codes aren't printed or offered on screen
 * for now, but approved records keep their code so this can be switched on later.
 */
export default async function ResultPage({ params }: { params: Promise<{ code: string }> }) {
  const { code } = await params
  const outcome = await checkByCode(code)

  return (
    <div className="bg-canvas py-10 sm:py-14">
      <div className="shell max-w-[860px]">
        <nav aria-label="Breadcrumb" className="mb-6 text-sm print:hidden">
          <Link href="/#verify" className="font-medium text-ink-muted hover:text-navy">
            Verify another certificate
          </Link>
        </nav>

        <VerifyResult outcome={outcome} size="full" />

        <div className="mt-6 flex flex-col gap-3 sm:flex-row print:hidden">
          <Link href="/#verify" className="btn-primary">
            <ShieldCheck className="h-4 w-4" aria-hidden />
            Check another certificate
          </Link>
          {outcome.result === 'verified' && <PrintButton />}
          <a href={`mailto:${UNIVERSITY.registrarEmail}?subject=${encodeURIComponent('Certificate query')}`} className="btn-outline">
            <Mail className="h-4 w-4" aria-hidden />
            Report a problem
          </a>
        </div>
      </div>
    </div>
  )
}
