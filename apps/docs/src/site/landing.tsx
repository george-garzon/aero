import { useRef, type CSSProperties, type ReactNode } from 'react'

import { CATALOG, REGISTRY, REPO_URL, installOrder } from '@/content'

import { column } from './chrome'
import { CodeBlock, CopyButton } from './code'
import { Coded, Floating, HomeSection, Lead, Phone, ScreenGroup, SpringSheet, With, useRise } from './home'
import { ArrowRight, GitHub } from './icons'
import { LivePreview } from './preview'
import { Link } from './router'

const at = (d: number) => ({ '--d': `${d}s` }) as CSSProperties
const quiet = 'press inline-flex h-[55px] items-center gap-2 rounded-full bg-[var(--home-pill)] px-6 text-body font-medium text-[var(--home-pill-ink)] hover:bg-[var(--home-pill-hover)]'
const link = 'text-foreground underline decoration-border-strong underline-offset-4 hover:decoration-foreground'

const SETUP = 'dart pub global activate --source path packages/aero_cli'

const USAGE = `AeroBox(
  className: 'bg-surface rounded-2xl p-4 gap-2 dark:bg-elevated',
  children: [
    AeroText('Total distance', className: 'text-sm text-muted'),
    AeroText('12,482 mi', className: 'text-3xl font-bold'),
    AeroButton('Share run', onPressed: share),
  ],
).animateIn(slide: 12)`

const CLI = `# aero.json and the core
aero init

# the files, and the files they need
aero add button tabs

# your copy against the registry
aero diff button`

const VARIANTS = ['dark:', 'ios:', 'android:', 'md:', 'pressed:', 'focus:', 'disabled:']

// One square per registry item, tinted by how many items it brings along.
const SQUARES = REGISTRY.items
  .map((item) => ({ id: item.id, depth: installOrder(item.id).length }))
  .map((s) => ({ ...s, shade: Math.min(100, 14 + (s.depth - 1) * 21) }))

const FAQ: { q: string; a: ReactNode }[] = [
  {
    q: 'Is Aero ready for production?',
    a: 'Not yet. It is a 0.1.0-dev preview: everything works from the repository, nothing is on pub.dev, and APIs will change before a release. It has not been measured on physical iOS or Android devices, so we make no performance claims.',
  },
  {
    q: 'How is it different from a package?',
    a: 'The `aero` command copies a component’s Dart file, and the files it needs, into your app. You read it, edit it and ship it like the rest of your code. If you would rather have a dependency, add `aero_kit` from git or a local path.',
  },
  {
    q: 'What happens to my edits when a component changes?',
    a: 'They stay. `aero diff` shows how your copy differs from the registry, and `aero add` stops instead of replacing a file you changed, unless you pass `--overwrite`.',
  },
  {
    q: 'Which platforms does it run on?',
    a: 'iOS and Android are the primary targets. The web is supported, and the previews on this site are a Flutter web build. macOS, Windows and Linux work, without tuning of their own yet. You need Flutter 3.44 or newer.',
  },
  {
    q: 'Can I change how it looks?',
    a: 'Yes. Pick a preset (minimal, native or logbook, each in light and dark), set an accent, or change any token. Components ask the theme for colours, so one change reaches all of them. Class strings and `style:` adjust a single widget.',
  },
  {
    q: 'Does it use native iOS or Android views?',
    a: 'No. Flutter draws every component. The native preset approximates each platform’s styling. The glass is modelled on iOS but drawn by Aero’s own shader, not Apple’s Liquid Glass.',
  },
  {
    q: 'What does it cost, and what does it depend on?',
    a: 'It is free under the MIT licence, and it depends only on the Flutter SDK. There is no account, no hosted service and no telemetry.',
  },
]

export function Landing() {
  const main = useRef<HTMLElement>(null)
  useRise(main)
  return (
    <main ref={main} id="content" tabIndex={-1} className="home outline-none">
      <section aria-labelledby="hero-title" className="home-band home-clip">
        <div className={`${column} px-4 pt-14 pb-20 text-center sm:px-10 md:pt-20 md:pb-28`}>
          <p className="enter text-body-sm text-muted-foreground" style={at(0.05)}>
            Aero · Flutter, refined.
          </p>
          <h1 id="hero-title" className="home-h1 enter mt-5" style={at(0.12)}>
            <With object="roller" eager tilt={8}>Styling</With> <span className="home-keep">& <With object="spring" eager tilt={0}>motion</With></span>
            <em className="block">for Flutter apps.</em>
          </h1>
          <p className="enter mx-auto mt-6 max-w-[50ch] text-body text-balance text-muted-foreground sm:text-lead" style={at(0.22)}>
            {CATALOG.length} mobile components, utility classes that resolve to typed Dart, and springs you can interrupt. Add what you need and keep the source.
          </p>
          <div className="enter mt-8 flex flex-wrap justify-center gap-2" style={at(0.3)}>
            <Link to="/docs/installation" className="home-cta">
              Get started <ArrowRight />
            </Link>
            <Link to="/docs/components" className={quiet}>
              Explore components
            </Link>
          </div>
          <div className="enter mx-auto mt-6 flex w-full max-w-[530px] items-center justify-between gap-3 rounded-2xl border border-border bg-surface py-1.5 pr-1.5 pl-4" style={at(0.36)}>
            <code className="min-w-0 truncate font-mono text-caption text-muted-foreground">
              <span className="text-faint select-none">$ </span>
              {SETUP}
            </code>
            <CopyButton text={SETUP} label="Copy setup command" />
          </div>
          <p className="enter mt-3 text-caption text-balance text-faint" style={at(0.36)}>
            Open source, MIT. A 0.1.0-dev preview: run it from a checkout.
          </p>

          <div className="enter relative mx-auto mt-16 w-[240px] text-left sm:w-[310px]" style={at(0.44)}>
            <div className="rotate-[-7deg]">
              <Phone screen="home" eager />
            </div>
            <div className="home-card absolute top-[21%] left-[-14%] z-[5] rotate-[-9deg] px-4 py-3 sm:left-[-70%] sm:px-6 sm:py-5">
              <p className="font-mono text-micro whitespace-nowrap sm:text-body">
                <span className="text-faint select-none">$ </span>aero add session-bar
              </p>
            </div>
            <div className="home-card absolute right-[-15%] bottom-[23%] z-[5] flex rotate-[6deg] items-center gap-3 px-4 py-3 sm:right-[-62%] sm:px-6 sm:py-4">
              <img src="/home/check.webp" alt="" width={480} height={480} className="size-7 sm:size-9" />
              <p className="text-body-sm font-semibold tracking-[-0.03em] whitespace-nowrap sm:text-[19px]">Yours to edit</p>
            </div>
            <Floating object="plane" className="top-[-3%] right-[-30%] w-[90px] sm:right-[-64%] sm:w-[170px]" drift={40} />
            <Floating object="toggle" className="bottom-[6%] left-[-26%] w-[96px] sm:left-[-68%] sm:w-[164px]" />
          </div>
        </div>
      </section>

      <HomeSection label="Components" className="pt-24 pb-20 md:pt-32 md:pb-28">
        <h2 className="home-h2">
          <With object="toggle" tilt={-6}>Components</With> <em className="max-sm:block">for whole screens.</em>
        </h2>
        <ScreenGroup />
        <p className="mx-auto mt-14 max-w-[56ch] text-center text-body-sm text-balance text-muted-foreground">
          Three screens from Logbook, a demo app in the showcase, built only from Aero components in the logbook preset. The data is made up. <Link to="/docs/screens/logbook" className={link}>See how it is put together</Link>.
        </p>
      </HomeSection>

      <HomeSection label="All components" className="py-20 md:py-24">
        <p className="mx-auto max-w-[34ch] text-center text-[22px] leading-[1.25] font-medium tracking-[-0.02em] text-balance sm:text-[28px]">
          {CATALOG.length} so far. <span className="text-muted-foreground">Each one is tested for touch targets, keyboard use and screen reader semantics.</span>
        </p>
        <ul className="mx-auto mt-9 flex max-w-[60rem] flex-wrap justify-center gap-x-5 gap-y-0.5 text-body text-muted-foreground">
          {CATALOG.map((p) => (
            <li key={p.path}>
              <Link to={p.path} className="inline-block py-1 transition-colors duration-150 hover:text-foreground">{p.title}</Link>
            </li>
          ))}
        </ul>
        <p className="mt-7 text-center text-body">
          <Link to="/docs/components" className="inline-flex items-center gap-1 font-medium text-foreground">
            All components <ArrowRight width={14} height={14} />
          </Link>
        </p>
      </HomeSection>

      <HomeSection label="Motion" band className="py-24 md:py-32">
        <h2 className="home-h2">
          Motion <em className="max-sm:block">you can interrupt.</em>
        </h2>
        <Lead>Change your mind halfway: press another height while the sheet is still moving. It turns around with the speed it had. Under reduced motion it goes straight there.</Lead>
        <SpringSheet />
      </HomeSection>

      <HomeSection label="Styling" className="py-24 md:py-32">
        <h2 className="home-h2">
          <With object="roller" tilt={10}>Classes in,</With> <em className="home-keep max-sm:block">Dart out.</em>
        </h2>
        <Lead>
          <Coded text="Write `bg-surface rounded-2xl p-4`, or the typed `AeroStyle` it parses to. Colours are roles, so dark mode and a new preset need no extra work." />
        </Lead>
        <ul aria-label="Some of the variants" className="mt-6 flex flex-wrap justify-center gap-1.5">
          {VARIANTS.map((v) => (
            <li key={v} className="rounded-full bg-[var(--home-pill)] px-3 py-1.5 font-mono text-caption text-[var(--home-pill-ink)]">{v}</li>
          ))}
        </ul>
        <div className="mx-auto mt-10 max-w-[720px]" data-rise>
          <CodeBlock code={USAGE} lang="dart" title="stat_card.dart" />
        </div>
        <p className="mt-6 text-center text-body-sm">
          <Link to="/docs/styling" className={link}>The full styling grammar</Link>
        </p>
      </HomeSection>

      <HomeSection label="Registry" band className="py-24 md:py-32">
        <h2 className="home-h2">
          <With object="cubes" tilt={4}>Own</With> <em className="home-keep max-sm:block">the source.</em>
        </h2>
        <Lead>
          <Coded text="`aero add button` copies the file into your app. Edit it freely: `aero diff` shows what changed, and nothing is overwritten without asking." />
        </Lead>
        <div className="mx-auto mt-14 grid max-w-[980px] items-center gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.05fr)] lg:gap-0" data-rise>
          <div className="home-card relative z-[1] mx-auto w-full max-w-[400px] p-5 sm:p-7 lg:rotate-[-4deg]">
            <div aria-hidden className="squares grid grid-cols-10 gap-1.5">
              {SQUARES.map((s) => (
                <i key={s.id} style={{ '--s': `${s.shade}%` } as CSSProperties} />
              ))}
              {Array.from({ length: (10 - (SQUARES.length % 10)) % 10 }, (_, i) => (
                <i key={i} />
              ))}
            </div>
            <p className="mt-5 text-body-sm text-pretty text-muted-foreground">
              <span className="font-semibold text-foreground">{SQUARES.length} items, one square each.</span> The stronger the blue, the more of the others it is built from.
            </p>
          </div>
          <div className="home-card overflow-hidden lg:-ml-6 lg:rotate-[2deg]">
            <CodeBlock code={CLI} lang="bash" bare className="!bg-transparent px-2 py-4 lg:py-6 lg:pl-10" />
          </div>
        </div>
      </HomeSection>

      <HomeSection label="Live preview" className="py-24 md:py-32">
        <h2 className="home-h2">
          <With object="plane" tilt={0}>Try it</With> <em className="home-keep max-sm:block">right here.</em>
        </h2>
        <Lead>The travel dashboard from the showcase, running as Flutter web. Drag the sheet, pick a seat, switch the theme at the top of the page.</Lead>
        <div className="mx-auto mt-12 max-w-[560px] overflow-hidden rounded-[22px] border border-border" data-rise>
          <LivePreview demo="travel-dashboard" instance="landing" phone />
        </div>
        <p className="mt-3 text-center text-caption text-faint">Fictional data.</p>
      </HomeSection>

      <HomeSection label="Questions" className="py-24 md:py-32">
        <div className="mx-auto max-w-[780px]">
          <h2 className="home-h2 !text-left sm:!text-[60px]">A few questions.</h2>
          <div className="faq mt-10 border-t border-border">
            {FAQ.map((f) => (
              <details key={f.q} className="border-b border-border">
                <summary className="flex min-h-[72px] items-center justify-between gap-6 py-4 text-[17px] font-semibold tracking-[-0.02em] text-foreground sm:text-[19px]">
                  {f.q}
                  <svg viewBox="0 0 16 16" width="16" height="16" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" aria-hidden className="plus shrink-0 text-muted-foreground">
                    <path d="M8 2.5v11M2.5 8h11" />
                  </svg>
                </summary>
                <p className="max-w-[62ch] pb-6 text-body text-pretty text-muted-foreground">{typeof f.a === 'string' ? <Coded text={f.a} /> : f.a}</p>
              </details>
            ))}
          </div>
        </div>
      </HomeSection>

      <HomeSection label="Open source" band className="pt-52 pb-44 md:py-48">
        <Floating object="plane" className="top-[7%] left-[5%] w-[84px] sm:left-[9%] sm:w-[130px] lg:w-[160px]" />
        <Floating object="toggle" className="top-[9%] right-[4%] w-[84px] sm:right-[10%] sm:w-[120px] lg:w-[150px]" drift={30} />
        <Floating object="roller" className="bottom-[7%] left-[6%] w-[80px] sm:left-[14%] sm:w-[120px] lg:w-[150px]" drift={34} />
        <Floating object="cubes" className="right-[6%] bottom-[7%] w-[88px] sm:right-[12%] sm:w-[130px] lg:w-[160px]" />
        <div className="relative z-[5] mx-auto flex max-w-[46rem] flex-col items-center">
          <h2 className="home-h2">
            <With object="check" tilt={0}>Open source,</With> <em className="block">from the first commit.</em>
          </h2>
          <Lead className="max-w-[48ch]">
            MIT licensed. The docs ship <a href="/llms.txt" className={link}>llms.txt</a> and a Markdown copy of every page, so coding agents use Aero correctly.
          </Lead>
          <div className="mt-8 flex flex-wrap justify-center gap-2">
            <Link to="/docs/installation" className="home-cta">
              Get started <ArrowRight />
            </Link>
            <a href={REPO_URL} target="_blank" rel="noreferrer" className={quiet}>
              <GitHub /> Star on GitHub
            </a>
            <a href={`${REPO_URL}/blob/main/CONTRIBUTING.md`} target="_blank" rel="noreferrer" className={quiet}>
              Contribute
            </a>
          </div>
        </div>
      </HomeSection>
    </main>
  )
}
