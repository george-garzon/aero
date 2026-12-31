import { useEffect, useRef, useState, type CSSProperties, type KeyboardEvent, type ReactNode, type RefObject } from 'react'

import { CATALOG } from '@/content'

import { Rivets, column } from './chrome'
import { IPHONE, IPhone } from './iphone'
import { Link } from './router'

// Pieces of the homepage. The objects are rendered by scripts/render-objects.mjs, the screens
// captured from the showcase by scripts/capture-screens.mjs.

export type ObjectName = 'plane' | 'spring' | 'check' | 'toggle' | 'cubes' | 'roller'
export type Screen = 'home' | 'session' | 'progress' | 'plan'

const SCREEN_ALT: Record<Screen, string> = {
  home: 'Logbook home screen: streak and weekly goals, today’s list and a running session above the navigation bar.',
  session: 'Logbook session screen: a table of sets with weights, reps and checkmarks, and a toolbar.',
  progress: 'Logbook progress screen: a week strip, a step count against its goal and a chart of the day.',
  plan: 'Logbook plan screen: day 42 of 92 with a grid of squares, one per day.',
}

/** A section inside the site's frame; `band` lays the pale band across the full width. */
export function HomeSection({ children, label, band = false, className = '' }: { children: ReactNode; label: string; band?: boolean; className?: string }) {
  return (
    <section aria-label={label} className={`home-clip border-t border-rail ${band ? 'home-band' : ''}`}>
      <div className={`${column} px-4 sm:px-10 ${className}`}>
        <Rivets />
        {children}
      </div>
    </section>
  )
}

/** An object in the line of a headline. It stays with the word before it. */
export function With({ children, object, tilt = -9, eager = false }: { children: string; object: ObjectName; tilt?: number; eager?: boolean }) {
  return (
    <span className="home-keep">
      {children}
      <img src={`/home/${object}.webp`} alt="" width={480} height={480} loading={eager ? 'eager' : 'lazy'} className="home-inline" style={{ rotate: `${tilt}deg` }} />
    </span>
  )
}

/** A loose object that drifts with the scroll. Place it with `className`. */
export function Floating({ object, className = '', drift = 50 }: { object: ObjectName; className?: string; drift?: number }) {
  return (
    <div aria-hidden className={`pointer-events-none absolute z-[4] ${className}`}>
      <img src={`/home/${object}.webp`} alt="" width={480} height={480} loading="lazy" className="home-object drift w-full" style={{ '--drift': `${drift}px` } as CSSProperties} />
    </div>
  )
}

export function Lead({ children, className = '' }: { children: ReactNode; className?: string }) {
  return <p className={`mx-auto mt-5 max-w-[54ch] text-center text-body text-balance text-muted-foreground sm:text-lead ${className}`}>{children}</p>
}

/** `code` spans in a content string. */
export function Coded({ text }: { text: string }) {
  return text.split(/(`[^`]+`)/).map((x, i) => (x.startsWith('`') ? <code key={i} className="font-mono text-[0.88em] whitespace-nowrap text-foreground">{x.slice(1, -1)}</code> : x))
}

/** A captured Logbook screen in an iPhone. The captures are always light, so the status bar is dark. */
export function Phone({ screen, eager = false, decorative = false, children }: { screen: Screen; eager?: boolean; decorative?: boolean; children?: ReactNode }) {
  return (
    <IPhone className="home-phone">
      <img src={`/home/screens/${screen}.webp`} alt={decorative ? '' : SCREEN_ALT[screen]} width={IPHONE.width * 2} height={IPHONE.height * 2} loading={eager ? 'eager' : 'lazy'} fetchPriority={eager ? 'high' : undefined} />
      {children}
    </IPhone>
  )
}

type View = { id: string; label: string; copy: string; uses: string[]; left: Screen; center: Screen; right: Screen }

const VIEWS: View[] = [
  {
    id: 'log',
    label: 'Log',
    copy: 'A table of sets you type into and check off, with a running timer and a floating toolbar. Last time’s numbers sit beside the new ones.',
    uses: ['entry-table', 'toolbar', 'session-bar'],
    left: 'home',
    center: 'session',
    right: 'progress',
  },
  {
    id: 'track',
    label: 'Track',
    copy: 'Pick a day on the week strip, then see the count against its goal and how the day compares with a usual one.',
    uses: ['week-strip', 'stat', 'area-chart', 'tabs'],
    left: 'plan',
    center: 'progress',
    right: 'home',
  },
  {
    id: 'plan',
    label: 'Plan',
    copy: 'A season as a grid, one square per day. Darker squares are better days, and the figures above it sum up the run so far.',
    uses: ['activity-grid', 'progress', 'section-header'],
    left: 'session',
    center: 'plan',
    right: 'progress',
  },
]
const SCREENS: Screen[] = ['home', 'session', 'progress', 'plan']

/** Pills that change which phone is in front. The phones trade places rather than being replaced. */
export function ScreenGroup() {
  const [at, setAt] = useState(0)
  const view = VIEWS[at]
  const onKey = (e: KeyboardEvent) => {
    const to = { ArrowRight: at + 1, ArrowLeft: at - 1, Home: 0, End: VIEWS.length - 1 }[e.key]
    if (to === undefined) return
    e.preventDefault()
    const next = (to + VIEWS.length) % VIEWS.length
    setAt(next)
    document.getElementById(`home-tab-${VIEWS[next].id}`)?.focus()
  }
  const uses = view.uses.flatMap((id) => CATALOG.find((p) => p.registry === id) ?? [])
  return (
    <>
      <div role="tablist" aria-label="Kinds of screen" onKeyDown={onKey} className="mt-8 flex justify-center gap-1.5">
        {VIEWS.map((v, i) => (
          <button key={v.id} id={`home-tab-${v.id}`} type="button" role="tab" aria-selected={i === at} aria-controls="home-screens" tabIndex={i === at ? 0 : -1} onClick={() => setAt(i)} className="press home-pill">
            {v.label}
          </button>
        ))}
      </div>
      <div id="home-screens" role="tabpanel" aria-labelledby={`home-tab-${view.id}`} tabIndex={0}>
        {/* Room for the longest copy at each width, so the phones do not jump. */}
        <div className="min-h-[13.5rem] sm:min-h-[9.5rem]">
          <Lead className="max-w-[50ch]">{view.copy}</Lead>
          <p className="mt-4 flex flex-wrap items-center justify-center gap-x-4 gap-y-1 text-body-sm">
            {uses.map((p) => (
              <Link key={p.path} to={p.path} className="py-1 font-medium text-foreground underline decoration-border-strong underline-offset-4 hover:decoration-foreground">
                {p.title}
              </Link>
            ))}
          </p>
        </div>
        <div className="relative mt-10" data-rise>
          <div className="phones">
            {SCREENS.map((s) => {
              const slot = s === view.center ? 'center' : s === view.left ? 'left' : s === view.right ? 'right' : 'out'
              return (
                <div key={s} className="slot" data-at={slot} aria-hidden={slot !== 'center'}>
                  <Phone screen={s} />
                </div>
              )
            })}
          </div>
          <Floating object="cubes" className="bottom-[4%] left-[-2%] w-[92px] sm:left-[14%] sm:w-[120px] lg:left-[25%] lg:w-[150px]" drift={36} />
        </div>
      </div>
    </>
  )
}

const DETENTS = [
  { label: 'Peek', y: 0.2 },
  { label: 'Half', y: 0.5 },
  { label: 'Full', y: 0.86 },
]
const ROWS = [68, 54, 74, 60, 66, 50, 70, 58]

/** A sheet on a damped spring. A new target keeps the current velocity, as `springTo` does in Aero. */
export function SpringSheet() {
  const sheet = useRef<HTMLDivElement>(null)
  const spring = useRef({ y: DETENTS[1].y, v: 0, to: DETENTS[1].y, raf: 0 })
  const [on, setOn] = useState(1)

  const go = (i: number) => {
    setOn(i)
    const s = spring.current
    const draw = () => sheet.current && (sheet.current.style.transform = `translateY(${(1 - s.y) * 100}%)`)
    s.to = DETENTS[i].y
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
      s.y = s.to
      s.v = 0
      return draw()
    }
    if (s.raf) return // already moving: only the target changes
    let last = performance.now()
    const step = (now: number) => {
      // Small fixed steps stay stable however long a frame took.
      let dt = Math.min(0.064, (now - last) / 1000)
      last = now
      for (; dt > 0; dt -= 0.004) {
        s.v += (170 * (s.to - s.y) - 19 * s.v) * 0.004
        s.y += s.v * 0.004
      }
      const done = Math.abs(s.to - s.y) < 0.0004 && Math.abs(s.v) < 0.004
      if (done) {
        s.y = s.to
        s.v = 0
      }
      draw()
      s.raf = done ? 0 : requestAnimationFrame(step)
    }
    s.raf = requestAnimationFrame(step)
  }
  useEffect(() => {
    const s = spring.current
    return () => {
      cancelAnimationFrame(s.raf)
      s.raf = 0
    }
  }, [])

  return (
    <div className="mt-8">
      <div role="group" aria-label="Sheet height" className="flex justify-center gap-1.5">
        {DETENTS.map((d, i) => (
          <button key={d.label} type="button" aria-pressed={i === on} onClick={() => go(i)} className="press home-pill">
            {d.label}
          </button>
        ))}
      </div>
      <div className="relative mx-auto mt-14 w-[250px] sm:w-[290px]" data-rise>
        <div className="rotate-[6deg]">
          <Phone screen="home" decorative>
            <div aria-hidden className="absolute inset-0 bg-[#0b1220]/25" />
            <div ref={sheet} aria-hidden className="absolute inset-x-0 bottom-0 h-full overflow-hidden rounded-t-[24px] bg-white shadow-[0_-12px_40px_rgb(16_38_71/0.18)]" style={{ transform: `translateY(${(1 - DETENTS[1].y) * 100}%)` }}>
              <div className="mx-auto mt-2 h-1 w-9 rounded-full bg-[#d4d7dd]" />
              <p className="mt-3 text-center text-[14px] font-semibold tracking-[-0.02em]">Bottom sheet</p>
              <div className="mt-3 px-4">
                {ROWS.map((w, i) => (
                  <div key={i} className="flex h-[52px] items-center gap-3 border-b border-[#eceef2]">
                    <span className="size-7 rounded-[8px]" style={{ background: ['#dfebff', '#ddf5e4', '#ffe9d6', '#ece4ff'][i % 4] }} />
                    <span className="h-2 rounded-full bg-[#e4e7ec]" style={{ width: `${w}%` }} />
                  </div>
                ))}
              </div>
            </div>
          </Phone>
        </div>
        <Floating object="spring" className="right-[-24%] bottom-[8%] w-[104px] sm:right-[-46%] sm:w-[170px]" />
      </div>
      <p className="mx-auto mt-12 max-w-[46ch] text-center text-caption text-balance text-faint">
        This sheet is a sketch in TypeScript. The real one, with drag, detents and focus handling, is on the{' '}
        <Link to="/docs/components/bottom-sheet" className="text-foreground underline decoration-border-strong underline-offset-4">Bottom Sheet</Link> page.
      </p>
    </div>
  )
}

/** Marks what is below the fold on load, and lets it rise as it arrives. Without script nothing is hidden. */
export function useRise(root: RefObject<HTMLElement | null>) {
  useEffect(() => {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const seen = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (!e.isIntersecting) continue
          e.target.setAttribute('data-rise', '')
          seen.unobserve(e.target)
        }
      },
      { rootMargin: '0px 0px -8% 0px' },
    )
    for (const el of root.current?.querySelectorAll('[data-rise]') ?? []) {
      if (el.getBoundingClientRect().top < innerHeight) continue
      el.setAttribute('data-rise', 'wait')
      seen.observe(el)
    }
    return () => {
      seen.disconnect()
      for (const el of root.current?.querySelectorAll('[data-rise=wait]') ?? []) el.setAttribute('data-rise', '')
    }
  }, [root])
}
