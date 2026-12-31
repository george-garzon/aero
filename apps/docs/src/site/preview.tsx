import { useEffect, useRef, useState, useSyncExternalStore } from 'react'

import { DEMOS } from '@/content'

import { CodeBlock } from './code'
import { GridBackdrop, Stage } from './chrome'
import { ArrowRight, Expand, Monitor, Phone, Reset } from './icons'
import { IPHONE, IPhone, IPhoneViewport } from './iphone'
import { useTheme } from './theme'

// Live Flutter previews. Each one is the showcase's Flutter web build in an iframe. A page's hero
// preview starts on load (autoStart); the others start on demand. Only one runs at a time: starting another stops the previous, so the page never
// holds more than one Flutter engine.

let active: string | null = null
const subs = new Set<() => void>()
const setActive = (key: string | null) => {
  active = key
  subs.forEach((s) => s())
}
const useActive = () =>
  useSyncExternalStore(
    (s) => {
      subs.add(s)
      return () => subs.delete(s)
    },
    () => active,
    () => null,
  )

// Whether /preview/ was built (pnpm preview:flutter). Checked once, on first start.
let built: Promise<boolean> | null = null
const checkBuilt = () =>
  (built ??= fetch('/preview/flutter_bootstrap.js', { method: 'HEAD' })
    .then((r) => r.ok && !(r.headers.get('content-type') ?? '').includes('text/html'))
    .catch(() => false))

type Msg = { source: 'aero-preview'; type: 'aero:ready'; demo: string }
const isReady = (d: unknown): d is Msg =>
  typeof d === 'object' && d !== null && (d as Msg).source === 'aero-preview' && (d as Msg).type === 'aero:ready' && typeof (d as Msg).demo === 'string'

/** `phone` keeps the space under the iPhone's status bar and home indicator clear, as a device would. */
export const previewUrl = (demo: string, theme: string, phone = false) =>
  `/preview/index.html?demo=${encodeURIComponent(demo)}&theme=${theme}&preset=minimal&platform=ios&embed=1${phone ? `&safe=${IPHONE.safeTop},${IPHONE.safeBottom}` : ''}`

/** The live preview area alone: poster, Run, controls. */
export function LivePreview({
  demo,
  instance,
  phone = false,
  height = 420,
  autoStart = false,
}: {
  demo: string
  instance: string
  phone?: boolean
  height?: number
  /** Start on mount instead of waiting for Run. Takes over from any preview already running. */
  autoStart?: boolean
}) {
  const theme = useTheme()
  const running = useActive() === instance
  const [frame, setFrame] = useState<'mobile' | 'desktop'>(phone ? 'mobile' : 'desktop')
  const [missing, setMissing] = useState(false)
  const [ready, setReady] = useState(false)
  const [nonce, setNonce] = useState(0)
  const iframe = useRef<HTMLIFrameElement>(null)
  // The theme the iframe was started with; later changes travel by message, not reload.
  const startTheme = useRef(theme)

  useEffect(() => {
    if (!running) return
    const onMessage = (e: MessageEvent) => {
      if (e.origin !== location.origin || e.source !== iframe.current?.contentWindow) return
      if (isReady(e.data) && e.data.demo === demo) setReady(true)
    }
    addEventListener('message', onMessage)
    return () => removeEventListener('message', onMessage)
  }, [running, demo])

  useEffect(() => {
    if (!running || !ready) return
    iframe.current?.contentWindow?.postMessage({ source: 'aero-docs', type: 'aero:theme', theme }, location.origin)
  }, [theme, running, ready])

  const run = async () => {
    if (!(await checkBuilt())) {
      setMissing(true)
      return
    }
    startTheme.current = theme
    setReady(false)
    setActive(instance)
  }

  // Latest theme for the auto-start below, without re-running it on theme changes.
  const themeNow = useRef(theme)
  themeNow.current = theme
  useEffect(() => {
    if (!autoStart) return
    let cancelled = false
    checkBuilt().then((ok) => {
      if (cancelled) return
      if (!ok) return setMissing(true)
      startTheme.current = themeNow.current
      setReady(false)
      setActive(instance)
    })
    return () => {
      cancelled = true
      if (active === instance) setActive(null)
    }
  }, [autoStart, instance])

  const mobile = frame === 'mobile'
  const Frame = mobile ? IPhoneFrame : WideFrame
  return (
    <div className="flex flex-col">
      <Stage className="overflow-hidden p-4 sm:p-8">
        <Frame height={height}>
          {/* The grid sits behind the showcased component: the embedded Flutter view is transparent. */}
          <GridBackdrop />
          {running ? (
            <iframe
              key={`${nonce}-${frame}`}
              ref={iframe}
              title={`Live Flutter preview: ${demo}`}
              src={previewUrl(demo, startTheme.current, mobile)}
              className="size-full border-0 bg-transparent"
              // Must match the embedded page's scheme, or browsers paint the iframe opaque in dark mode.
              style={{ colorScheme: 'light' }}
            />
          ) : (
            <div className="flex size-full flex-col items-center justify-center gap-4 p-6 text-center">
              <p className="font-mono text-caption text-muted-foreground">Live Flutter preview · {demo}</p>
              {missing ? (
                <p role="status" className="max-w-[36ch] text-body-sm text-muted-foreground">
                  The Flutter web build is not on this server. Run <code className="font-mono text-foreground">pnpm preview:flutter</code> in <code className="font-mono text-foreground">apps/docs</code>, then reload. The Code tab works without it.
                </p>
              ) : (
                <>
                  <button type="button" onClick={run} className="home-cta">
                    Run live preview <ArrowRight />
                  </button>
                  <p className="max-w-[40ch] text-caption text-faint">Starts the real Flutter component, built for the web. One preview runs at a time.</p>
                </>
              )}
            </div>
          )}
        </Frame>
      </Stage>
      <div className="flex flex-wrap items-center gap-1 border-t border-border px-2 py-1.5">
        <div role="group" aria-label="Frame" className="flex items-center rounded-lg p-0.5">
          <FrameButton on={frame === 'mobile'} onClick={() => { startTheme.current = theme; setReady(false); setFrame('mobile') }} label="iPhone 18 frame">
            <Phone />
          </FrameButton>
          <FrameButton on={frame === 'desktop'} onClick={() => { startTheme.current = theme; setReady(false); setFrame('desktop') }} label="Full width">
            <Monitor />
          </FrameButton>
        </div>
        <span className="ml-auto" />
        {running && (
          <>
            <IconButton label="Reset preview" onClick={() => { startTheme.current = theme; setReady(false); setNonce((n) => n + 1) }}>
              <Reset />
            </IconButton>
            <IconButton label="Stop preview" onClick={() => setActive(null)}>
              <span aria-hidden className="size-2.5 rounded-[2px] bg-current" />
            </IconButton>
          </>
        )}
        <a
          href={previewUrl(demo, theme).replace('&embed=1', '')}
          target="_blank"
          rel="noreferrer"
          aria-label="Open preview full screen in a new tab"
          className="press inline-flex size-8 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground"
        >
          <Expand />
        </a>
      </div>
    </div>
  )
}

type FrameProps = { height: number; children: React.ReactNode }

function IPhoneFrame({ children }: FrameProps) {
  return (
    <IPhone className="w-full max-w-[370px]">
      <IPhoneViewport>{children}</IPhoneViewport>
    </IPhone>
  )
}

function WideFrame({ height, children }: FrameProps) {
  return (
    <div className="relative isolate w-full overflow-hidden rounded-xl border border-border bg-background" style={{ height }}>
      {children}
    </div>
  )
}

function FrameButton({ on, onClick, label, children }: { on: boolean; onClick: () => void; label: string; children: React.ReactNode }) {
  return (
    <button
      type="button"
      aria-pressed={on}
      aria-label={label}
      onClick={onClick}
      className={`press inline-flex size-8 items-center justify-center rounded-lg ${on ? 'bg-muted text-foreground' : 'text-muted-foreground hover:text-foreground'}`}
    >
      {children}
    </button>
  )
}

function IconButton({ label, onClick, children }: { label: string; onClick: () => void; children: React.ReactNode }) {
  return (
    <button type="button" aria-label={label} onClick={onClick} className="press inline-flex size-8 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground">
      {children}
    </button>
  )
}

/** A demo: Preview | Code tabs. The code is the checked-in Dart file itself. */
export function DemoTabs({ id, instance, title, autoStart }: { id: string; instance: string; title?: string; autoStart?: boolean }) {
  const demo = DEMOS[id]
  if (!demo) throw new Error(`Unknown demo "${id}"`)
  const [tab, setTab] = useState<'preview' | 'code'>('preview')
  const tabs = ['preview', 'code'] as const
  const onKey = (e: React.KeyboardEvent) => {
    if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return
    e.preventDefault()
    const next = tab === 'preview' ? 'code' : 'preview'
    setTab(next)
    document.getElementById(`${instance}-tab-${next}`)?.focus()
  }
  return (
    <div className="overflow-hidden rounded-2xl border border-border bg-background">
      <div className="flex h-11 items-center gap-1 border-b border-border px-2">
        <div role="tablist" aria-label={title ?? `${id} example`} className="flex items-center gap-0.5" onKeyDown={onKey}>
          {tabs.map((t) => (
            <button
              key={t}
              id={`${instance}-tab-${t}`}
              role="tab"
              type="button"
              aria-selected={tab === t}
              aria-controls={`${instance}-panel-${t}`}
              tabIndex={tab === t ? 0 : -1}
              onClick={() => setTab(t)}
              className={`press h-8 rounded-lg px-3 text-ui capitalize ${tab === t ? 'bg-muted font-medium text-foreground' : 'text-muted-foreground hover:text-foreground'}`}
            >
              {t}
            </button>
          ))}
        </div>
        <span className="ml-auto truncate pr-2 font-mono text-micro text-muted-foreground">{demo.file.split('/').pop()}</span>
      </div>
      {/* The preview stays mounted so a running Flutter app keeps its state while you read the code. */}
      <div id={`${instance}-panel-preview`} role="tabpanel" aria-labelledby={`${instance}-tab-preview`} hidden={tab !== 'preview'}>
        <LivePreview demo={id} instance={instance} phone={demo.phone} height={380} autoStart={autoStart} />
      </div>
      <div id={`${instance}-panel-code`} role="tabpanel" aria-labelledby={`${instance}-tab-code`} hidden={tab !== 'code'}>
        <div className="flex items-center justify-between border-b border-border pr-1 pl-4">
          <span className="truncate font-mono text-micro text-faint">{demo.file}</span>
        </div>
        <div className="max-h-[560px] overflow-auto">
          <CodeBlock code={demo.source} lang="dart" bare />
        </div>
      </div>
    </div>
  )
}
