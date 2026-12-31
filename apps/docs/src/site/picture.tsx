// Pictures drawn by the app renderer, and the clips some of them play.
import { useCallback, useEffect, useRef, useState } from 'react'

import { GLASS, type Block } from '@/content'

import { Inline } from './chrome'
import { Play } from './icons'
import { Link } from './router'

type ImageBlock = Extract<Block, { type: 'image' }>

/** Plays its clip once when it scrolls into view, unless the reader prefers less motion. */
export function Picture({ block }: { block: ImageBlock }) {
  const { clip } = block
  const img = useRef<HTMLImageElement>(null)
  const file = useRef<Promise<Blob> | null>(null)
  const url = useRef('')
  const [src, setSrc] = useState(block.src)

  // A browser only restarts an animated image it has not seen, so each run gets its own address.
  const play = useCallback(async () => {
    if (!clip) return
    file.current ??= fetch(clip).then((r) => {
      if (!r.ok) throw new Error(`${clip}: ${r.status}`)
      return r.blob()
    })
    try {
      const next = URL.createObjectURL(await file.current)
      if (url.current) URL.revokeObjectURL(url.current)
      url.current = next
      setSrc(next)
    } catch {
      file.current = null // The still stays; the button tries again.
    }
  }, [clip])

  useEffect(() => {
    const el = img.current
    if (!clip || !el || matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const seen = new IntersectionObserver(
      ([entry]) => {
        if (!entry?.isIntersecting) return
        seen.disconnect()
        void play()
      },
      { threshold: 0.8 },
    )
    seen.observe(el)
    return () => seen.disconnect()
  }, [clip, play])

  useEffect(() => () => URL.revokeObjectURL(url.current), [])

  return (
    <figure className="flex flex-col items-center gap-3 rounded-2xl border border-border bg-muted/40 p-4 sm:p-8">
      <img
        ref={img}
        src={src}
        alt={block.alt}
        width={block.width}
        height={block.height}
        loading="lazy"
        className="h-auto w-full rounded-[28px]"
        style={{ maxWidth: block.width }}
      />
      {clip && (
        <button
          type="button"
          onClick={() => void play()}
          className="press inline-flex h-11 items-center gap-1.5 rounded-lg border border-border bg-background px-3 text-ui text-foreground hover:bg-muted sm:h-8"
        >
          <Play width={14} height={14} /> Play
        </button>
      )}
      {block.caption && (
        <figcaption className="max-w-[56ch] text-center text-caption text-muted-foreground">
          <Inline text={block.caption} />
        </figcaption>
      )}
    </figure>
  )
}

export function GlassGrid() {
  return (
    <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3">
      {GLASS.map(({ page, glass }) => (
        <li key={page.path}>
          <Link to={`${page.path}#glass`} className="press flex h-full flex-col gap-2 rounded-xl border border-border p-2 hover:bg-muted/60">
            <img src={glass.src} alt="" width={glass.width} height={glass.height} loading="lazy" className="aspect-[4/3] h-auto w-full rounded-lg object-cover" />
            <span className="px-1 pb-1 text-body-sm font-medium text-foreground">{page.title}</span>
          </Link>
        </li>
      ))}
    </ul>
  )
}
