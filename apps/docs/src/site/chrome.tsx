import { Fragment, type CSSProperties, type ReactNode } from 'react'

import { Link } from './router'

/** The column every page shares, header to footer: 1320px, faint rails on both sides. */
export const column = 'relative mx-auto w-[calc(100%-2rem)] max-w-[1320px] border-x border-rail sm:w-[calc(100%-3rem)]'

const rivetAt: Record<'tl' | 'tr' | 'bl' | 'br', CSSProperties> = {
  tl: { left: -0.5, top: -0.5, translate: '-50% -50%' },
  tr: { right: -0.5, top: -0.5, translate: '50% -50%' },
  bl: { left: -0.5, bottom: -0.5, translate: '-50% 50%' },
  br: { right: -0.5, bottom: -0.5, translate: '50% 50%' },
}

/** Rivets on the corners of the nearest positioned box: where a rail meets a divider. */
export function Rivets({ at = ['tl', 'tr'] }: { at?: (keyof typeof rivetAt)[] }) {
  return (
    <>
      {at.map((k) => (
        <i key={k} aria-hidden className="rivet" style={rivetAt[k]} />
      ))}
    </>
  )
}

/** A full-bleed divider with the column inside it. */
export function FrameSection({ children, id, inner = '', label }: { children: ReactNode; id?: string; inner?: string; label?: string }) {
  return (
    <section id={id} aria-label={label} className="border-t border-rail">
      <div className={`${column} ${inner}`}>
        <Rivets />
        {children}
      </div>
    </section>
  )
}

/** `code`, **bold** and [links](/path) inside a content string. */
export function Inline({ text }: { text: string }) {
  const parts = text.split(/(`[^`]+`|\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\))/g)
  return (
    <>
      {parts.map((p, i) => {
        if (p.startsWith('`') && p.endsWith('`'))
          return (
            <code key={i} className="rounded-[5px] border border-border bg-muted px-1 py-px font-mono text-[0.86em] text-foreground [overflow-wrap:anywhere]">
              {p.slice(1, -1)}
            </code>
          )
        if (p.startsWith('**')) return <strong key={i} className="font-medium text-foreground">{p.slice(2, -2)}</strong>
        const link = /^\[([^\]]+)\]\(([^)]+)\)$/.exec(p)
        if (link)
          return (
            <Link key={i} to={link[2]} className="text-foreground underline decoration-border-strong underline-offset-4 hover:decoration-foreground">
              {link[1]}
            </Link>
          )
        return <Fragment key={i}>{p}</Fragment>
      })}
    </>
  )
}

/** The quiet surface previews sit on. */
export function Stage({ children, className = '' }: { children: ReactNode; className?: string }) {
  return <div className={`relative flex items-center justify-center bg-stage ${className}`}>{children}</div>
}

export function Wordmark({ className = '' }: { className?: string }) {
  return (
    <span className={`inline-flex items-center gap-2 ${className}`}>
      <svg viewBox="0 0 32 32" aria-hidden className="size-6">
        <rect width="32" height="32" rx="8" fill="currentColor" />
        <path d="M9 23 16 8l7 15M11.6 18h8.8" fill="none" stroke="var(--background)" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
      </svg>
      <span className="text-[17px] font-semibold tracking-[-0.03em]">Aero</span>
    </span>
  )
}

export function Badge({ children, tone = 'neutral' }: { children: ReactNode; tone?: 'neutral' | 'ok' | 'warn' }) {
  const t = tone === 'ok' ? 'text-ok' : tone === 'warn' ? 'text-warn' : 'text-muted-foreground'
  return <span className={`inline-flex h-6 items-center gap-1.5 rounded-full border border-border px-2.5 font-mono text-micro ${t}`}>{children}</span>
}

const GRID_COLS = 13
const GRID_ROWS = 8

/** Opacity of one cell: an elliptical falloff from the centre, solid in the
 *  middle and gone by the edges (fitted to the design's reference values). */
function cellOpacity(col: number, row: number) {
  const dx = (col - (GRID_COLS - 1) / 2) / 6.5
  const dy = (row - (GRID_ROWS - 1) / 2) / 4
  return Math.min(1, Math.max(0, (1 - Math.hypot(dx, dy)) * 1.9))
}

const GRID_OPACITY = Array.from({ length: GRID_COLS * GRID_ROWS }, (_, i) => Number(cellOpacity(i % GRID_COLS, Math.floor(i / GRID_COLS)).toFixed(3)))

/** The faded hairline grid behind a showcased component. Decorative, static,
 *  and centred on the nearest positioned box (give that box `isolate`). */
export function GridBackdrop() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none absolute top-1/2 left-1/2 -z-10 grid -translate-x-1/2 -translate-y-1/2 grid-cols-[repeat(13,40px)]"
    >
      {GRID_OPACITY.map((opacity, i) => (
        <span key={i} className="relative size-10" style={{ opacity }}>
          <span className="absolute inset-x-0 top-0 h-px bg-black/10 dark:bg-white/10" />
          <span className="absolute inset-y-0 left-0 w-px bg-black/10 dark:bg-white/10" />
        </span>
      ))}
    </div>
  )
}
