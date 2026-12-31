import { useEffect, useLayoutEffect, useMemo, useRef, useState, type ReactNode } from 'react'

import {
  CATALOG,
  GROUPS,
  PAGES,
  REPO_URL,
  anchor,
  headings,
  installOrder,
  markdownPath,
  pageByPath,
  registryItem,
  type Block,
  type Page,
} from '@/content'
import type { PropRow } from '@/content/types'

import { Badge, Inline, column } from './chrome'
import { CodeBlock, InstallCommand } from './code'
import { ArrowLeft, ArrowRight, ArrowUp, Check, Copy, External, FileText, GitHub, Hash, Minus } from './icons'
import { GlassGrid, Picture } from './picture'
import { DemoTabs } from './preview'
import { Link, useRouter } from './router'

// ── Sidebar ──

const row = (active: boolean) =>
  `relative flex h-8 items-center gap-2 rounded-lg pr-2 pl-3 transition-colors duration-150 focus-visible:outline-offset-[-2px] ${
    active ? 'bg-muted font-medium text-foreground' : 'text-muted-foreground hover:bg-muted/60 hover:text-foreground'
  }`

export function Sidebar() {
  const { path } = useRouter()
  return (
    <aside className="sticky top-14 hidden h-[calc(100dvh-3.5rem)] w-[248px] shrink-0 flex-col py-8 pr-4 pl-4 lg:flex">
      <nav aria-label="Docs" className="flex min-h-0 flex-1 flex-col gap-7 overflow-y-auto overscroll-contain text-ui [scrollbar-width:thin]">
        {GROUPS.map((g) => (
          <div key={g.id} className="flex flex-col gap-0.5">
            <p className="pb-2 pl-3 text-caption font-medium text-muted-foreground">{g.title}</p>
            {PAGES.filter((p) => p.group === g.id).map((p) => (
              <Link key={p.path} to={p.path} className={row(path === p.path)}>
                <span className="truncate">{p.title}</span>
              </Link>
            ))}
          </div>
        ))}
        <div className="flex flex-col gap-0.5">
          <p className="pb-2 pl-3 text-caption font-medium text-muted-foreground">Resources</p>
          <Link to="/changelog" className={row(path === '/changelog')}>Changelog</Link>
          <a href="/llms.txt" className={row(false)}>
            <span className="font-mono text-caption">llms.txt</span>
          </a>
        </div>
      </nav>
    </aside>
  )
}

export function DocsShell({ children }: { children: ReactNode }) {
  return (
    <div className={`${column} flex min-h-[calc(100dvh-3.5rem)] gap-10 px-4 sm:px-6 lg:pl-0 xl:gap-14`}>
      <Sidebar />
      <main id="content" tabIndex={-1} className="flex min-w-0 flex-1 outline-none">
        {children}
      </main>
    </div>
  )
}

// ── Blocks ──

function H({ text, level = 2 }: { text: string; level?: 2 | 3 }) {
  const id = anchor(text)
  const Tag = level === 2 ? 'h2' : 'h3'
  return (
    <Tag id={id} className={`group flex scroll-mt-20 items-center gap-2 text-foreground ${level === 2 ? 'pt-10 text-title font-semibold tracking-[-0.02em]' : 'pt-4 text-lead font-semibold'}`}>
      {text}
      <a href={`#${id}`} aria-label={`Link to ${text}`} className="heading-anchor text-faint hover:text-foreground">
        <Hash width={15} height={15} />
      </a>
    </Tag>
  )
}

function When({ use, avoid }: { use: string[]; avoid: string[] }) {
  const col = (title: string, items: string[], good: boolean) => (
    <div className="flex flex-col gap-3 bg-background p-5">
      <p className="text-ui font-medium text-foreground">{title}</p>
      <ul className="flex flex-col gap-2.5">
        {items.map((i, n) => (
          <li key={n} className="flex gap-2.5 text-body-sm text-muted-foreground">
            {good ? <Check aria-hidden className="mt-1 size-3.5 shrink-0 text-ok" /> : <Minus aria-hidden className="mt-1 size-3.5 shrink-0 text-faint" />}
            <span>
              <Inline text={i} />
            </span>
          </li>
        ))}
      </ul>
    </div>
  )
  return (
    <div className="grid gap-px overflow-hidden rounded-xl border border-border bg-border sm:grid-cols-2">
      {col('Use it for', use, true)}
      {col('Not for', avoid, false)}
    </div>
  )
}

function Props({ rows, title }: { rows: PropRow[]; title?: string }) {
  return (
    <div className="flex flex-col gap-2">
      {title && <p className="pt-2 font-mono text-ui font-medium text-foreground">{title}</p>}
      <div className="overflow-x-auto rounded-xl border border-border">
        <table className="w-full min-w-[560px] border-collapse text-left text-ui">
          <thead>
            <tr className="border-b border-border text-caption text-muted-foreground">
              <th scope="col" className="w-[38%] px-4 py-2.5 font-medium">Prop</th>
              <th scope="col" className="w-[30%] px-4 py-2.5 font-medium">Type</th>
              <th scope="col" className="px-4 py-2.5 font-medium">Default</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.name} className="border-b border-border align-top last:border-0">
                <td className="px-4 py-3">
                  <code className="font-mono font-medium text-foreground">{r.name}</code>
                  {r.required && <span className="ml-2 text-micro text-warn">required</span>}
                  <p className="mt-1 leading-relaxed text-muted-foreground">
                    <Inline text={r.description} />
                  </p>
                </td>
                <td className="px-4 py-3 font-mono text-caption text-(--tok-type) [overflow-wrap:anywhere]">{r.type}</td>
                <td className="px-4 py-3 font-mono text-caption text-muted-foreground">{r.default ?? '—'}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  )
}

function Table({ head, rows }: { head: string[]; rows: string[][] }) {
  return (
    <div className="overflow-x-auto rounded-xl border border-border">
      <table className="w-full min-w-[480px] border-collapse text-left text-body-sm">
        <thead>
          <tr className="border-b border-border text-caption text-muted-foreground">
            {head.map((h) => (
              <th key={h} scope="col" className="px-4 py-2.5 font-medium">{h}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((r, n) => (
            <tr key={n} className="border-b border-border align-top last:border-0">
              {r.map((c, k) => (
                <td key={k} className={`px-4 py-3 ${k === 0 ? 'text-foreground' : 'text-muted-foreground'}`}>
                  <Inline text={c} />
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

function Install({ item }: { item: string }) {
  const order = installOrder(item)
  const files = order.flatMap((o) => registryItem(o)?.files ?? [])
  return (
    <div className="flex flex-col gap-3">
      <InstallCommand item={item} />
      <p className="text-body-sm text-muted-foreground">
        Installs {order.map((o, i) => (
          <span key={o}>
            {i > 0 && (i === order.length - 1 ? ' and ' : ', ')}
            <code className="font-mono text-foreground">{o}</code>
          </span>
        ))}{' '}
        into <code className="font-mono text-foreground">lib/aero/</code>. No pub packages needed.{' '}
        <Link to="/docs/installation" className="text-foreground underline decoration-border-strong underline-offset-4">Set up the CLI</Link>.
      </p>
      <details className="group rounded-xl border border-border">
        <summary className="cursor-pointer list-none px-4 py-2.5 text-ui text-muted-foreground hover:text-foreground">
          <span className="inline-block transition-transform group-open:rotate-90 motion-reduce:transition-none">›</span> Manual installation
        </summary>
        <div className="border-t border-border px-4 py-3">
          <p className="pb-2 text-body-sm text-muted-foreground">Copy these files from the repository, keeping the folder structure:</p>
          <ul className="flex flex-col gap-1 font-mono text-caption">
            {files.map((f) => (
              <li key={f.source} className="flex flex-wrap gap-x-2 [overflow-wrap:anywhere]">
                <a href={`${REPO_URL}/blob/main/${f.source}`} target="_blank" rel="noreferrer" className="text-foreground underline decoration-border-strong underline-offset-4">{f.source}</a>
                <span className="text-faint">→ lib/aero/{f.target}</span>
              </li>
            ))}
          </ul>
        </div>
      </details>
    </div>
  )
}

export function ComponentGrid() {
  return (
    <ul className="grid gap-3 sm:grid-cols-2">
      {CATALOG.map((p) => {
        const item = registryItem(p.registry!)
        return (
          <li key={p.path}>
            <Link to={p.path} className="press flex h-full flex-col gap-2 rounded-xl border border-border p-4 hover:bg-muted/60">
              <span className="flex items-center justify-between gap-2">
                <span className="text-body font-medium text-foreground">{p.title}</span>
                {item && <span className="font-mono text-micro text-faint">{item.category}</span>}
              </span>
              <span className="text-body-sm text-muted-foreground">{p.description}</span>
              <code className="mt-auto pt-1 font-mono text-micro text-faint">aero add {p.registry}</code>
            </Link>
          </li>
        )
      })}
    </ul>
  )
}

function BlockView({ block, page, n }: { block: Block; page: Page; n: number }) {
  switch (block.type) {
    case 'p':
      return (
        <p className="text-body text-muted-foreground">
          <Inline text={block.text} />
        </p>
      )
    case 'h':
      return <H text={block.text} level={block.level} />
    case 'list': {
      const Tag = block.ordered ? 'ol' : 'ul'
      return (
        <Tag className={`flex flex-col gap-2 pl-5 text-body text-muted-foreground marker:text-faint ${block.ordered ? 'list-decimal' : 'list-disc'}`}>
          {block.items.map((i, k) => (
            <li key={k}>
              <Inline text={i} />
            </li>
          ))}
        </Tag>
      )
    }
    case 'note':
      return (
        <p className={`rounded-xl border px-4 py-3 text-body-sm leading-relaxed text-muted-foreground ${block.tone === 'warn' ? 'border-warn/30 bg-warn/5' : 'border-border bg-muted/50'}`}>
          <Inline text={block.text} />
        </p>
      )
    case 'image':
      return <Picture block={block} />
    case 'glass':
      return <GlassGrid />
    case 'code':
      return <CodeBlock code={block.code} lang={block.lang} title={block.title} />
    case 'demo':
      return (
        <figure className="flex flex-col gap-3">
          {block.title && <figcaption className="text-body-sm font-medium text-foreground">{block.title}</figcaption>}
          <DemoTabs id={block.id} instance={`${page.path}-${n}`} />
          {block.caption && (
            <p className="text-body-sm text-muted-foreground">
              <Inline text={block.caption} />
            </p>
          )}
        </figure>
      )
    case 'install':
      return (
        <>
          <H text="Installation" />
          <Install item={block.item} />
        </>
      )
    case 'when':
      return <When use={block.use} avoid={block.avoid} />
    case 'props':
      return <Props rows={block.rows} title={block.title} />
    case 'table':
      return <Table head={block.head} rows={block.rows} />
    case 'components':
      return <ComponentGrid />
    case 'related':
      return (
        <div className="flex flex-wrap items-center gap-2 pt-6 text-ui">
          <span className="text-faint">Related</span>
          {block.slugs.map((s) => (
            <Link key={s} to={s} className="press rounded-full border border-border px-3 py-1 text-muted-foreground hover:text-foreground">
              {pageByPath(s)?.title ?? s}
            </Link>
          ))}
        </div>
      )
  }
}

// ── Table of contents ──

const useIsoLayoutEffect = typeof window === 'undefined' ? useEffect : useLayoutEffect

export function Toc({ items }: { items: { id: string; text: string }[] }) {
  const [active, setActive] = useState<string | null>(null)
  const [mark, setMark] = useState<{ y: number; h: number } | null>(null)
  const list = useRef<HTMLUListElement>(null)
  useEffect(() => {
    const els = items.map((i) => document.getElementById(i.id)).filter((e): e is HTMLElement => !!e)
    if (!els.length) return
    setActive(els[0].id)
    const io = new IntersectionObserver(
      (entries) => {
        const hit = entries.filter((e) => e.isIntersecting).sort((a, b) => a.boundingClientRect.top - b.boundingClientRect.top)[0]
        if (hit) setActive(hit.target.id)
      },
      { rootMargin: '-72px 0px -60% 0px' },
    )
    els.forEach((e) => io.observe(e))
    return () => io.disconnect()
  }, [items])
  useIsoLayoutEffect(() => {
    const a = list.current?.querySelector<HTMLElement>(`[data-toc="${active}"]`)
    setMark(a ? { y: a.offsetTop, h: a.offsetHeight } : null)
  }, [active, items])
  if (items.length < 2) return null
  return (
    <aside className="sticky top-14 -mx-1 hidden h-fit max-h-[calc(100dvh-3.5rem)] w-[208px] shrink-0 overflow-y-auto px-1 py-14 xl:block">
      <p className="pb-3 text-caption font-medium text-faint">On this page</p>
      <ul ref={list} className="relative flex flex-col border-l border-border text-ui">
        {mark && (
          <span
            aria-hidden
            className="absolute top-0 -left-px w-px bg-foreground transition-[translate,height] duration-200 ease-(--ease-out) motion-reduce:transition-none"
            style={{ translate: `0 ${mark.y}px`, height: mark.h }}
          />
        )}
        {items.map((i) => (
          <li key={i.id}>
            <a
              href={`#${i.id}`}
              data-toc={i.id}
              aria-current={active === i.id ? 'location' : undefined}
              className={`block py-1 pl-3 transition-colors duration-150 ${active === i.id ? 'text-foreground' : 'text-muted-foreground hover:text-foreground'}`}
            >
              {i.text}
            </a>
          </li>
        ))}
      </ul>
      <a href="#top" className="mt-5 inline-flex items-center gap-1.5 text-caption text-faint transition-colors hover:text-foreground">
        <ArrowUp width={12} height={12} /> Back to top
      </a>
    </aside>
  )
}

// ── Article ──

const outlineButton = 'press inline-flex h-7 items-center gap-1.5 rounded-lg border border-border px-2.5 text-caption text-muted-foreground hover:bg-muted hover:text-foreground'

function CopyPage({ page }: { page: Page }) {
  const [done, setDone] = useState(false)
  const copy = async () => {
    try {
      const text = await fetch(markdownPath(page)).then((r) => (r.ok ? r.text() : Promise.reject(new Error(String(r.status)))))
      await navigator.clipboard.writeText(text)
    } catch {
      return
    }
    setDone(true)
    setTimeout(() => setDone(false), 1400)
  }
  return (
    <>
      <button type="button" onClick={copy} className={outlineButton}>
        {done ? <Check width={13} height={13} /> : <Copy width={13} height={13} />}
        Copy page
      </button>
      <span role="status" className="sr-only">{done ? 'Page copied as Markdown' : ''}</span>
    </>
  )
}

const platformLabel: Record<string, string> = { ios: 'iOS', android: 'Android', web: 'Web', macos: 'macOS', windows: 'Windows', linux: 'Linux' }

export function DocArticle({ page }: { page: Page }) {
  const i = PAGES.indexOf(page)
  const prev = PAGES[i - 1]
  const next = PAGES[i + 1]
  const group = GROUPS.find((g) => g.id === page.group)!
  const toc = useMemo(() => headings(page), [page])
  const item = page.registry ? registryItem(page.registry) : undefined
  const showItemMeta = item && page.group === 'components'
  return (
    <div className="flex min-w-0 flex-1 gap-12">
      <article className="mx-auto flex w-full max-w-[760px] min-w-0 flex-col gap-5 py-10 md:py-14">
        <header id="top" className="flex scroll-mt-20 flex-col gap-3 pb-3">
          <div className="flex items-center justify-between gap-4">
            <p className="font-mono text-caption text-faint">{group.title}</p>
            <div className="flex items-center gap-1.5">
              {prev && (
                <Link to={prev.path} aria-label={`Previous: ${prev.title}`} className="press inline-flex size-7 items-center justify-center rounded-lg border border-border text-muted-foreground hover:bg-muted hover:text-foreground">
                  <ArrowLeft width={14} height={14} />
                </Link>
              )}
              {next && (
                <Link to={next.path} aria-label={`Next: ${next.title}`} className="press inline-flex size-7 items-center justify-center rounded-lg border border-border text-muted-foreground hover:bg-muted hover:text-foreground">
                  <ArrowRight width={14} height={14} />
                </Link>
              )}
            </div>
          </div>
          <h1 className="text-[34px] leading-[1.08] font-semibold tracking-[-0.035em] text-balance text-foreground sm:text-[40px]">{page.title}</h1>
          {page.api && <p className="font-mono text-ui text-muted-foreground">{page.api}</p>}
          <p className="max-w-[60ch] text-lead text-muted-foreground">{page.description}</p>
          {showItemMeta && (
            <div className="flex flex-wrap items-center gap-2 pt-1">
              <Badge tone="warn">{item.status}</Badge>
              <Badge>v{item.version}</Badge>
              <span className="text-caption text-faint">{item.platforms.map((p) => platformLabel[p] ?? p).join(' · ')}</span>
            </div>
          )}
          <div className="flex flex-wrap gap-2 pt-1">
            <CopyPage page={page} />
            <a href={markdownPath(page)} className={outlineButton}>
              <FileText width={13} height={13} /> Markdown
            </a>
            {page.source && (
              <a href={`${REPO_URL}/blob/main/${page.source}`} target="_blank" rel="noreferrer" className={outlineButton}>
                <GitHub className="size-3.5" /> Source <External width={11} height={11} />
              </a>
            )}
          </div>
        </header>
        {page.hero && (
          <section aria-labelledby={page.group === 'start' ? undefined : 'preview'}>
            {page.group !== 'start' && <h2 id="preview" className="sr-only scroll-mt-20">Preview</h2>}
            <DemoTabs id={page.hero} instance={`${page.path}-hero`} autoStart />
          </section>
        )}
        {page.blocks.map((b, k) => (
          <BlockView key={k} block={b} page={page} n={k} />
        ))}
        <nav aria-label="Pagination" className="mt-10 grid grid-cols-2 gap-3 text-ui">
          {prev ? (
            <Link to={prev.path} className="flex flex-col gap-1 rounded-xl border border-border p-4 transition-colors hover:bg-muted">
              <span className="flex items-center gap-1 text-muted-foreground"><ArrowLeft width={14} height={14} /> Previous</span>
              <span className="font-medium text-foreground">{prev.title}</span>
            </Link>
          ) : (
            <span />
          )}
          {next && (
            <Link to={next.path} className="flex flex-col items-end gap-1 rounded-xl border border-border p-4 text-right transition-colors hover:bg-muted">
              <span className="flex items-center gap-1 text-muted-foreground">Next <ArrowRight width={14} height={14} /></span>
              <span className="font-medium text-foreground">{next.title}</span>
            </Link>
          )}
        </nav>
      </article>
      <Toc items={toc} />
    </div>
  )
}
