import type { CSSProperties } from 'react'

import { CATALOG, REPO_URL } from '@/content'

import { FrameSection, column } from './chrome'
import { CodeBlock, CopyButton } from './code'
import { ArrowRight, GitHub } from './icons'
import { LivePreview } from './preview'
import { Link } from './router'

const at = (d: number) => ({ '--d': `${d}s` }) as CSSProperties
const h2 = 'text-[30px] leading-[1.08] font-semibold tracking-[-0.035em] text-balance text-foreground sm:text-[44px]'

const SETUP = 'dart pub global activate --source path packages/aero_cli'

const USAGE = `AeroBox(
  className: 'bg-surface rounded-2xl p-4 gap-2 dark:bg-elevated',
  children: [
    AeroText('Total distance', className: 'text-sm text-muted'),
    AeroText('12,482 mi', className: 'text-3xl font-bold'),
    AeroButton('Share run', onPressed: share),
  ],
).animateIn(slide: 12)`

const STEPS = [
  {
    fig: 'Style',
    title: 'Utilities that resolve to Dart',
    body: 'Write `bg-surface rounded-2xl p-4 dark:bg-elevated` or the typed AeroStyle it parses to. Variants for dark mode, iOS and Android, breakpoints and press states.',
  },
  {
    fig: 'Motion',
    title: 'Springs you can interrupt',
    body: 'Press feedback, sliding thumbs and sheets settle on springs that keep their velocity when retargeted, and step aside for reduced motion.',
  },
  {
    fig: 'Registry',
    title: 'Source you own',
    body: '`aero add button` copies the file into your app. Edit it freely; `aero diff` shows what changed, and nothing is overwritten without asking.',
  },
]

export function Landing() {
  return (
    <main id="content" tabIndex={-1} className="outline-none">
      <section aria-labelledby="hero-title">
        <div className={`${column} grid grid-cols-1 items-center gap-12 px-5 pt-16 pb-20 sm:px-10 md:pt-24 lg:grid-cols-[minmax(0,1fr)_auto] lg:gap-16 lg:pb-28`}>
          <div className="flex min-w-0 flex-col items-start">
            <p className="enter font-mono text-caption text-muted-foreground" style={at(0.05)}>
              Open source · MIT · Preview
            </p>
            <h1 id="hero-title" className="enter mt-5 text-[64px] leading-[0.95] font-semibold tracking-[-0.055em] text-foreground sm:text-[96px]" style={at(0.15)}>
              Aero
            </h1>
            <p className="enter mt-3 text-[28px] leading-[1.1] font-medium tracking-[-0.03em] text-foreground sm:text-[40px]" style={at(0.25)}>
              Flutter, refined.
            </p>
            <p className="enter mt-6 max-w-[38ch] text-lead text-muted-foreground sm:text-[19px]" style={at(0.35)}>
              Beautiful mobile interfaces. Effortless styling. Fluid motion.
            </p>
            <div className="enter mt-9 flex flex-wrap gap-2.5" style={at(0.45)}>
              <Link to="/docs/installation" className="press inline-flex h-11 items-center gap-2 rounded-full bg-foreground px-5 text-ui font-medium text-background hover:opacity-90">
                Get started <ArrowRight width={14} height={14} />
              </Link>
              <Link to="/docs/components" className="press inline-flex h-11 items-center rounded-full border border-border-strong px-5 text-ui font-medium text-foreground hover:bg-muted">
                Explore components
              </Link>
              <a href={REPO_URL} target="_blank" rel="noreferrer" className="press inline-flex h-11 items-center gap-2 rounded-full px-4 text-ui font-medium text-muted-foreground hover:bg-muted hover:text-foreground">
                <GitHub /> GitHub
              </a>
            </div>
            <div className="enter mt-10 flex w-full max-w-[460px] items-center justify-between gap-3 rounded-xl border border-border bg-code py-1.5 pr-1.5 pl-4" style={at(0.55)}>
              <code className="min-w-0 truncate font-mono text-caption text-muted-foreground">
                <span className="text-faint select-none">$ </span>
                {SETUP}
              </code>
              <CopyButton text={SETUP} label="Copy setup command" />
            </div>
          </div>
          <div className="enter w-full min-w-0 lg:w-[420px]" style={at(0.4)}>
            <div className="overflow-hidden rounded-2xl border border-border">
              <LivePreview demo="travel-dashboard" instance="landing" phone height={680} />
            </div>
            <p className="mt-3 text-center text-caption text-faint">The travel dashboard from the showcase, running as Flutter web. Fictional data.</p>
          </div>
        </div>
      </section>

      <FrameSection inner="px-6 pt-20 pb-24 sm:pt-24" label="Components">
        <p className="mx-auto max-w-[30ch] text-center text-[24px] leading-[1.2] font-medium tracking-[-0.02em] text-balance sm:text-[32px]">
          <span className="text-foreground">A small set, made carefully.</span> <span className="text-muted-foreground">Each one tested for touch, keyboard and screen readers.</span>
        </p>
        <ul className="mx-auto mt-10 flex max-w-[52rem] flex-wrap justify-center gap-x-6 gap-y-2 text-body text-muted-foreground">
          {CATALOG.map((p) => (
            <li key={p.path}>
              <Link to={p.path} className="transition-colors duration-150 hover:text-foreground">{p.title}</Link>
            </li>
          ))}
          <li>
            <Link to="/docs/components" className="inline-flex items-center gap-1 text-foreground">
              All components <ArrowRight width={14} height={14} />
            </Link>
          </li>
        </ul>
        <p className="mt-6 text-center text-caption text-faint">Inputs, navigation bar, dialogs, toasts, charts and more are planned.</p>
      </FrameSection>

      <FrameSection inner="px-6 py-24 sm:px-10 md:py-32" label="How it works">
        <h2 className={`${h2} mx-auto max-w-[20ch] text-center`}>Style, motion and a registry, in one workflow.</h2>
        <div className="mt-14 grid gap-12 md:mt-20 md:grid-cols-3 md:gap-8">
          {STEPS.map((s) => (
            <div key={s.fig} className="flex flex-col">
              <p className="font-mono text-caption text-muted-foreground">{s.fig}</p>
              <p className="mt-4 text-lead font-medium tracking-[-0.01em] text-foreground">{s.title}</p>
              <p className="mt-2 max-w-[36ch] text-body text-pretty text-muted-foreground">
                {s.body.split(/(`[^`]+`)/).map((x, i) =>
                  x.startsWith('`') ? <code key={i} className="font-mono text-[0.88em] text-foreground">{x.slice(1, -1)}</code> : x,
                )}
              </p>
            </div>
          ))}
        </div>
        <div className="mx-auto mt-16 max-w-[720px]">
          <CodeBlock code={USAGE} lang="dart" title="stat_card.dart" />
        </div>
      </FrameSection>

      <FrameSection inner="px-6 py-24 sm:px-10 md:py-28" label="Open source">
        <div className="mx-auto flex max-w-[40rem] flex-col items-center gap-5 text-center">
          <h2 className={h2}>Open source, from the first commit.</h2>
          <p className="max-w-[48ch] text-lead text-pretty text-muted-foreground">
            MIT licensed. No hosted service, no account, no telemetry. The docs ship <a href="/llms.txt" className="text-foreground underline decoration-border-strong underline-offset-4">llms.txt</a> and per-page Markdown so coding agents use Aero correctly.
          </p>
          <div className="flex flex-wrap justify-center gap-2.5 pt-2">
            <a href={REPO_URL} target="_blank" rel="noreferrer" className="press inline-flex h-11 items-center gap-2 rounded-full bg-foreground px-5 text-ui font-medium text-background hover:opacity-90">
              <GitHub /> Star on GitHub
            </a>
            <a href={`${REPO_URL}/blob/main/CONTRIBUTING.md`} target="_blank" rel="noreferrer" className="press inline-flex h-11 items-center rounded-full border border-border-strong px-5 text-ui font-medium text-foreground hover:bg-muted">
              Contribute
            </a>
          </div>
        </div>
      </FrameSection>
    </main>
  )
}
