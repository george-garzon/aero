import { useState, type ReactNode } from 'react'

import { Check, Copy } from './icons'

export type Lang = 'dart' | 'bash' | 'json' | 'yaml' | 'text'

const DART = new RegExp(
  [
    String.raw`(?<comment>\/\/[^\n]*|\/\*[\s\S]*?\*\/)`,
    String.raw`(?<string>'''[\s\S]*?'''|"""[\s\S]*?"""|r?'(?:[^'\\\n]|\\.)*'|r?"(?:[^"\\\n]|\\.)*")`,
    String.raw`\b(?<keyword>import|export|library|part|show|hide|as|class|enum|extends|implements|with|mixin|extension|on|const|final|var|late|required|static|void|return|if|else|for|in|while|switch|case|default|break|continue|new|this|super|null|true|false|async|await|yield|try|catch|finally|throw|override|get|set|typedef|is|factory|sealed|base|abstract)\b`,
    String.raw`(?<number>\b0x[0-9A-Fa-f]+\b|\b\d+(?:\.\d+)?\b)`,
    String.raw`(?<type>@\w+|\b[A-Z][A-Za-z0-9_]*\b)`,
  ].join('|'),
  'g',
)
const BASH = /(?<comment>#[^\n]*)|(?<string>'[^'\n]*'|"[^"\n]*")|(?<type>--?[\w-]+)|^(?<keyword>[\w-]+)/gm
const JSON_RE = /(?<type>"[^"\n]*"(?=\s*:))|(?<string>"[^"\n]*")|(?<number>\b-?\d+(?:\.\d+)?\b|\btrue\b|\bfalse\b|\bnull\b)/g
const YAML = /(?<comment>#[^\n]*)|(?<type>^\s*[\w-]+(?=:))|(?<string>'[^'\n]*'|"[^"\n]*")/gm

function highlight(code: string, lang: Lang): ReactNode[] {
  const re = lang === 'dart' ? DART : lang === 'bash' ? BASH : lang === 'json' ? JSON_RE : lang === 'yaml' ? YAML : null
  if (!re) return [code]
  const out: ReactNode[] = []
  let last = 0
  for (const m of code.matchAll(re)) {
    const kind = Object.entries(m.groups ?? {}).find(([, v]) => v !== undefined)?.[0]
    if (!kind || m.index === undefined || m[0] === '') continue
    if (m.index > last) out.push(code.slice(last, m.index))
    out.push(
      <span key={m.index} className={`tok-${kind}`}>
        {m[0]}
      </span>,
    )
    last = m.index + m[0].length
  }
  out.push(code.slice(last))
  return out
}

/** Copies `text`; a polite live region says so for screen readers. */
export function CopyButton({ text, label = 'Copy code', className = '' }: { text: string; label?: string; className?: string }) {
  const [done, setDone] = useState(false)
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(text)
    } catch {
      return
    }
    setDone(true)
    setTimeout(() => setDone(false), 1400)
  }
  return (
    <>
      <button
        type="button"
        onClick={copy}
        aria-label={label}
        className={`press inline-flex size-8 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground ${className}`}
      >
        {done ? <Check width={15} height={15} /> : <Copy width={15} height={15} />}
      </button>
      <span role="status" className="sr-only">
        {done ? 'Copied' : ''}
      </span>
    </>
  )
}

export function CodeBlock({ code, lang, title, bare = false, className = '' }: { code: string; lang: Lang; title?: string; bare?: boolean; className?: string }) {
  const body = (
    <div className="relative">
      <pre className="overflow-x-auto px-4 py-3.5 font-mono text-ui leading-[1.7] [scrollbar-width:thin]" tabIndex={0}>
        <code>{highlight(code.trimEnd(), lang)}</code>
      </pre>
      {!title && <CopyButton text={code.trimEnd()} className="absolute top-2 right-2 bg-code" />}
    </div>
  )
  if (bare) return <div className={`bg-code ${className}`}>{body}</div>
  return (
    <div className={`overflow-hidden rounded-xl border border-border bg-code ${className}`}>
      {title && (
        <div className="flex h-10 items-center justify-between border-b border-border pr-1 pl-4">
          <span className="font-mono text-micro text-muted-foreground">{title}</span>
          <CopyButton text={code.trimEnd()} />
        </div>
      )}
      {body}
    </div>
  )
}

/** The install command for a registry item, copyable. */
export function InstallCommand({ item }: { item: string }) {
  const cmd = `aero add ${item}`
  return (
    <div className="flex items-center justify-between gap-3 rounded-xl border border-border bg-code py-1.5 pr-1.5 pl-4">
      <code className="min-w-0 truncate font-mono text-ui">
        <span className="text-faint select-none">$ </span>
        <span className="tok-keyword">aero</span> add <span className="text-foreground">{item}</span>
      </code>
      <CopyButton text={cmd} label={`Copy ${cmd}`} />
    </div>
  )
}
