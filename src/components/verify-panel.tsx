'use client'

import { useActionState, useEffect, useRef } from 'react'
import { Loader2, RotateCcw, ShieldCheck } from 'lucide-react'
import { checkCertificate, type CheckState } from '@/app/actions'
import { VerifyResult } from './verify-result'

/**
 * The public check: matric number + surname. The QR route (/c/<code>) still works
 * underneath for later, but isn't offered here for now.
 */
export function VerifyPanel({ examples }: { examples?: { reg: string; surname: string; expect: string }[] }) {
  const [state, formAction, pending] = useActionState<CheckState, FormData>(checkCertificate, {})
  const resultRef = useRef<HTMLDivElement>(null)
  const regRef = useRef<HTMLInputElement>(null)
  const surnameRef = useRef<HTMLInputElement>(null)

  useEffect(() => {
    if (state.outcome) resultRef.current?.scrollIntoView({ behavior: 'smooth', block: 'nearest' })
  }, [state.outcome])

  return (
    <div className="card overflow-hidden shadow-lift">
      <div className="border-b border-line px-6 pb-5 pt-6">
        <h2 className="text-xl font-semibold">Check a certificate</h2>
        <p className="mt-1 text-sm text-ink-muted">Enter the graduate’s matric number and surname. Free, no account needed.</p>
      </div>

      <form action={formAction} className="space-y-4 px-6 py-6" noValidate>
        <div>
          <label htmlFor="reg" className="mb-1.5 block text-sm font-medium text-navy">
            Matric number
          </label>
          <input
            ref={regRef}
            id="reg"
            name="reg"
            className="field font-display tracking-wide"
            placeholder="e.g. TSU/19/CSC/1045 or TSU/PG/22/CS/0003"
            defaultValue={state.reg}
            key={`reg-${state.reg ?? ''}`}
            autoComplete="off"
            autoCapitalize="characters"
            spellCheck={false}
            inputMode="text"
            required
          />
        </div>
        <div>
          <label htmlFor="surname" className="mb-1.5 block text-sm font-medium text-navy">
            Surname
          </label>
          <input
            ref={surnameRef}
            id="surname"
            name="surname"
            className="field"
            placeholder="e.g. Joseph"
            defaultValue={state.surname}
            key={`surname-${state.surname ?? ''}`}
            autoComplete="off"
            spellCheck={false}
            required
          />
          <p className="mt-1.5 text-xs text-ink-muted">Family name only. Capital letters don’t matter.</p>
        </div>

        {state.error && (
          <p role="alert" className="rounded-lg border border-status-revoked/20 bg-status-revoked-bg px-4 py-3 text-sm text-status-revoked">
            {state.error}
          </p>
        )}

        <button type="submit" className="btn-primary w-full" disabled={pending}>
          {pending ? <Loader2 className="h-4 w-4 animate-spin" aria-hidden /> : <ShieldCheck className="h-4 w-4" aria-hidden />}
          {pending ? 'Checking the register…' : 'Check certificate'}
        </button>
      </form>

      {state.outcome && (
        <div ref={resultRef} className="space-y-3 border-t border-line bg-canvas/50 px-6 py-6">
          <VerifyResult outcome={state.outcome} />
          <form action={formAction}>
            <input type="hidden" name="reset" value="1" />
            <button type="submit" className="inline-flex items-center gap-1.5 text-sm font-semibold text-navy underline-offset-2 hover:underline">
              <RotateCcw className="h-3.5 w-3.5" aria-hidden /> Check another certificate
            </button>
          </form>
        </div>
      )}

      {examples && examples.length > 0 && !state.outcome && (
        <div className="border-t border-dashed border-line bg-navy-50/50 px-6 py-4 text-[13px]">
          <p className="font-medium text-navy">Testing? Try a sample record:</p>
          <ul className="mt-2 space-y-1.5">
            {examples.map((x) => (
              <li key={x.reg}>
                <button
                  type="button"
                  className="text-left text-navy underline-offset-2 hover:underline"
                  onClick={() => {
                    if (regRef.current) regRef.current.value = x.reg
                    if (surnameRef.current) surnameRef.current.value = x.surname
                    regRef.current?.focus()
                  }}
                >
                  <span className="font-display tracking-wide">{x.reg}</span> + {x.surname}
                </button>
                <span className="text-ink-muted"> → {x.expect}</span>
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  )
}
