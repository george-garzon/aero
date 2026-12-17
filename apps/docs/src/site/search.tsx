import { useEffect, useMemo, useRef, useState } from 'react'

import { SEARCH } from '@/content'

import { Search as SearchIcon } from './icons'
import { useRouter } from './router'

const score = (q: string, s: string) => {
  const t = s.toLowerCase()
  if (t.startsWith(q)) return 3
  if (t.includes(` ${q}`)) return 2
  if (t.includes(q)) return 1
  return 0
}

/** Ctrl/Cmd+K search over pages and headings. A modal listbox: arrows move, Enter opens. */
export function SearchDialog({ open, onClose }: { open: boolean; onClose: () => void }) {
  const [q, setQ] = useState('')
  const [i, setI] = useState(0)
  const input = useRef<HTMLInputElement>(null)
  const { navigate } = useRouter()
  const results = useMemo(() => {
    const query = q.trim().toLowerCase()
    if (!query) return SEARCH.filter((r) => !r.hash).slice(0, 12)
    return SEARCH.map((r) => ({ r, s: score(query, r.title) * 2 + score(query, r.text) }))
      .filter((x) => x.s > 0)
      .sort((a, b) => b.s - a.s)
      .slice(0, 20)
      .map((x) => x.r)
  }, [q])

  useEffect(() => {
    if (!open) return
    setQ('')
    setI(0)
    const prev = document.activeElement as HTMLElement | null
    requestAnimationFrame(() => input.current?.focus())
    return () => prev?.focus?.()
  }, [open])

  if (!open) return null
  const go = (n: number) => {
    const r = results[n]
    if (!r) return
    onClose()
    navigate(r.path + (r.hash ? `#${r.hash}` : ''))
  }
  return (
    <div className="fade fixed inset-0 z-50 flex items-start justify-center bg-black/30 px-4 pt-[12vh] backdrop-blur-[2px]" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div role="dialog" aria-modal="true" aria-label="Search the docs" className="pop-in w-full max-w-[560px] overflow-hidden rounded-2xl border border-border-strong bg-background shadow-2xl">
        <div className="flex items-center gap-3 border-b border-border px-4">
          <SearchIcon className="shrink-0 text-muted-foreground" />
          <input
            ref={input}
            value={q}
            onChange={(e) => {
              setQ(e.target.value)
              setI(0)
            }}
            onKeyDown={(e) => {
              if (e.key === 'Escape') onClose()
              else if (e.key === 'ArrowDown') {
                e.preventDefault()
                setI((n) => Math.min(n + 1, results.length - 1))
              } else if (e.key === 'ArrowUp') {
                e.preventDefault()
                setI((n) => Math.max(n - 1, 0))
              } else if (e.key === 'Enter') go(i)
            }}
            role="combobox"
            aria-expanded="true"
            aria-controls="search-results"
            aria-activedescendant={results[i] ? `sr-${i}` : undefined}
            placeholder="Search pages and sections"
            className="h-12 w-full bg-transparent text-body outline-none placeholder:text-faint"
          />
          <kbd className="rounded-md border border-border px-1.5 font-mono text-micro text-faint">Esc</kbd>
        </div>
        <ul id="search-results" role="listbox" aria-label="Results" className="max-h-[50vh] overflow-y-auto p-1.5">
          {results.length === 0 && <li className="px-3 py-6 text-center text-body-sm text-muted-foreground">No results for “{q}”.</li>}
          {results.map((r, n) => (
            <li
              key={r.path + r.hash}
              id={`sr-${n}`}
              role="option"
              aria-selected={n === i}
              onMouseMove={() => setI(n)}
              onClick={() => go(n)}
              className={`flex cursor-pointer items-baseline justify-between gap-3 rounded-lg px-3 py-2 ${n === i ? 'bg-muted' : ''}`}
            >
              <span className="min-w-0 truncate text-ui text-foreground">
                {r.hash && <span className="text-faint"># </span>}
                {r.title}
              </span>
              <span className="shrink-0 text-caption text-faint">{r.group}</span>
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}
