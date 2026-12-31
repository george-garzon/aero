/** Inline text: `code`, **bold** and [links](/docs/...) are rendered; nothing else. */
export type Inline = string

export type PropRow = {
  name: string
  type: string
  default?: string
  required?: boolean
  description: Inline
}

export type Block =
  | { type: 'p'; text: Inline }
  | { type: 'h'; text: string; level?: 2 | 3 }
  | { type: 'list'; items: Inline[]; ordered?: boolean }
  | { type: 'note'; text: Inline; tone?: 'info' | 'warn' }
  /** `width` and `height` are the size it is shown at. `clip` is an animated WebP that plays once. */
  | { type: 'image'; src: string; clip?: string; alt: string; width: number; height: number; caption?: Inline }
  /** A tile for each component that draws on glass. */
  | { type: 'glass' }
  | { type: 'code'; code: string; lang: 'dart' | 'bash' | 'json' | 'yaml' | 'text'; title?: string }
  /** A live Flutter preview with the checked-in Dart source in its Code tab. */
  | { type: 'demo'; id: string; title?: string; caption?: Inline }
  /** `aero add <item>` plus the manual fallback, from the registry manifest. */
  | { type: 'install'; item: string }
  | { type: 'when'; use: Inline[]; avoid: Inline[] }
  | { type: 'props'; rows: PropRow[]; title?: string }
  | { type: 'table'; head: string[]; rows: Inline[][] }
  /** The grid of shipped components, from the registry. */
  | { type: 'components' }
  | { type: 'related'; slugs: string[] }

export type Group = 'start' | 'guides' | 'components' | 'screens' | 'resources'

export type Page = {
  /** The URL path, e.g. /docs/components/button. */
  path: string
  group: Group
  title: string
  /** The Dart name, shown under the title on component pages. */
  api?: string
  description: string
  /** The registry item this page documents. */
  registry?: string
  /** The demo shown first, under the header. */
  hero?: string
  /** Source file linked by the Source button. */
  source?: string
  blocks: Block[]
}
