import { RELEASES } from '@/content'

import { Inline } from './chrome'
import { Toc } from './docs'

const kindClass = { new: 'text-ok', improved: 'text-(--tok-type)', fixed: 'text-warn' } as const

export function Changelog() {
  const items = RELEASES.map((r) => ({ id: `v${r.version.replace(/\./g, '-')}`, text: r.version }))
  return (
    <div className="flex min-w-0 flex-1 gap-12">
      <article className="mx-auto flex w-full max-w-[760px] min-w-0 flex-col gap-5 py-10 md:py-14">
        <header id="top" className="flex flex-col gap-3 pb-6">
          <p className="font-mono text-caption text-faint">Resources</p>
          <h1 className="text-[40px] leading-[1.08] font-semibold tracking-[-0.035em] text-foreground">Changelog</h1>
          <p className="text-lead text-muted-foreground">What changed in each release. Aero is in preview; nothing is published to pub.dev yet.</p>
        </header>
        {RELEASES.map((r, n) => (
          <section key={r.version} aria-labelledby={items[n].id} className="flex flex-col gap-4 border-t border-border pt-8">
            <div className="flex flex-wrap items-baseline gap-3">
              <h2 id={items[n].id} className="scroll-mt-20 font-mono text-title font-semibold text-foreground">{r.version}</h2>
              <span className="text-body-sm text-muted-foreground">{r.title}</span>
              <time dateTime={r.date} className="ml-auto font-mono text-caption text-faint">{r.date}</time>
            </div>
            <ul className="flex flex-col gap-2.5">
              {r.items.map((i, k) => (
                <li key={k} className="flex gap-3 text-body text-muted-foreground">
                  <span className={`w-16 shrink-0 pt-0.5 font-mono text-micro uppercase ${kindClass[i.kind]}`}>{i.kind}</span>
                  <span><Inline text={i.text} /></span>
                </li>
              ))}
            </ul>
          </section>
        ))}
      </article>
      <Toc items={items} />
    </div>
  )
}
