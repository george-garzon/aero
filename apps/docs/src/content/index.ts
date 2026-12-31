import demosJson from '@/generated/demos.json'
import registryJson from '@/generated/registry.json'

import { COMPONENTS, SCREENS } from './components'
import { glassBlocks, glassEntry } from './glass'
import { GUIDES, REPO_URL, RESOURCES, START } from './guides'
import type { Block, Group, Page } from './types'

export { REPO_URL }
export type { Block, Group, Page }

export const VERSION = '0.1.0-dev.1'
export const SITE_NAME = 'Aero'
export const TAGLINE = 'Flutter, refined.'

export type RegistryItem = {
  id: string
  type: 'core' | 'component'
  title: string
  description: string
  category: string
  version: string
  status: string
  files: { source: string; target: string }[]
  dependencies: string[]
  registryDependencies: string[]
  platforms: string[]
  examples?: string[]
  docs?: string
}
export type Registry = { name: string; version: string; homepage: string; license: string; items: RegistryItem[] }
/** `phone`: a full screen rather than a component, so its preview opens in an iPhone. */
export type Demo = { id: string; file: string; source: string; phone: boolean }

export const REGISTRY = registryJson as Registry
export const DEMOS = demosJson as Record<string, Demo>

export const registryItem = (id: string) => REGISTRY.items.find((i) => i.id === id)

/** Installed order of an item's registry dependencies, the item last. */
export function installOrder(id: string, seen = new Set<string>()): string[] {
  if (seen.has(id)) return []
  seen.add(id)
  const item = registryItem(id)
  if (!item) return []
  return [...item.registryDependencies.flatMap((d) => installOrder(d, seen)), id]
}

export const GROUPS: { id: Group; title: string }[] = [
  { id: 'start', title: 'Get started' },
  { id: 'guides', title: 'Foundations' },
  { id: 'components', title: 'Components' },
  { id: 'screens', title: 'Screens' },
  { id: 'resources', title: 'Tooling' },
]

const withGlass = (p: Page): Page => ({ ...p, blocks: [...glassBlocks(p.path), ...p.blocks] })

export const PAGES: Page[] = [...START, ...GUIDES, ...COMPONENTS.map(withGlass), ...SCREENS, ...RESOURCES]
export const pageByPath = (path: string) => PAGES.find((p) => p.path === path)

/** The shipped components, from the registry, in docs order. */
export const CATALOG = COMPONENTS.filter((p) => p.registry)

/** The ones that draw on glass, with their pictures. */
export const GLASS = CATALOG.flatMap((p) => {
  const glass = glassEntry(p.path)
  return glass ? [{ page: p, glass }] : []
})

export type Release = { version: string; date: string; title: string; items: { kind: 'new' | 'improved' | 'fixed'; text: string }[] }
export const RELEASES: Release[] = [
  {
    version: '0.1.0-dev.1',
    date: '2026-12-15',
    title: 'First preview',
    items: [
      { kind: 'new', text: 'Core: semantic tokens, minimal and native presets in light and dark, an animated theme scope, `AeroApp`.' },
      { kind: 'new', text: 'Style engine: utility class strings with dark, platform, breakpoint and state variants, a typed `AeroStyle`, diagnostics with suggestions, and a parse cache.' },
      { kind: 'new', text: 'Motion: `AeroPressable`, `AeroAnimateIn`, `AeroAnimatedNumber`, spring helpers and opt-in haptics.' },
      { kind: 'new', text: 'Components: Button and IconButton, Card, Tabs, Bottom Sheet.' },
      { kind: 'new', text: 'Showcase app with a travel dashboard, embedded on this site as live Flutter web previews.' },
      { kind: 'new', text: 'Registry manifest and the `aero` CLI for source-owned installs.' },
      { kind: 'new', text: 'This documentation site, with `llms.txt`, per-page Markdown and registry JSON.' },
    ],
  },
]

/** Heading ids: lowercase words joined by dashes. */
export const anchor = (text: string) =>
  text
    .toLowerCase()
    .replace(/[`*]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '')

export const headings = (page: Page) => {
  const out: { id: string; text: string; level: 2 | 3 }[] = []
  if (page.hero && page.group !== 'start') out.push({ id: 'preview', text: 'Preview', level: 2 })
  for (const b of page.blocks) {
    if (b.type === 'h') out.push({ id: anchor(b.text), text: b.text, level: b.level ?? 2 })
    if (b.type === 'install') out.push({ id: 'installation', text: 'Installation', level: 2 })
  }
  return out
}

export const markdownPath = (page: Page) => (page.path === '/docs' ? '/docs/index.md' : `${page.path}.md`)

const strip = (s: string) => s.replace(/\[([^\]]+)\]\(([^)]+)\)/g, '[$1]($2)')

function blockMarkdown(b: Block): string {
  switch (b.type) {
    case 'p':
      return strip(b.text)
    case 'h':
      return `${'#'.repeat(b.level ?? 2)} ${b.text}`
    case 'list':
      return b.items.map((i, n) => `${b.ordered ? `${n + 1}.` : '-'} ${strip(i)}`).join('\n')
    case 'note':
      return `> ${strip(b.text)}`
    case 'image':
      return `![${b.alt}](${b.src})${b.caption ? `\n\n${strip(b.caption)}` : ''}`
    case 'code':
      return '```' + b.lang + '\n' + b.code + '\n```'
    case 'demo': {
      const d = DEMOS[b.id]
      return `${b.title ? `### ${b.title}\n\n` : ''}${b.caption ? strip(b.caption) + '\n\n' : ''}\`${d.file}\`:\n\n\`\`\`dart\n${d.source.trimEnd()}\n\`\`\``
    }
    case 'install': {
      const order = installOrder(b.item)
      return `## Installation\n\n\`\`\`bash\naero add ${b.item}\n\`\`\`\n\nInstalls: ${order.map((o) => `\`${o}\``).join(', ')}. Manual: copy ${order
        .flatMap((o) => registryItem(o)!.files.map((f) => `\`${f.source}\` → \`lib/aero/${f.target}\``))
        .join(', ')}.`
    }
    case 'when':
      return `**Use it for**\n\n${b.use.map((u) => `- ${u}`).join('\n')}\n\n**Not for**\n\n${b.avoid.map((u) => `- ${u}`).join('\n')}`
    case 'props':
      return `${b.title ? `### ${b.title}\n\n` : ''}| Prop | Type | Default | Description |\n| --- | --- | --- | --- |\n${b.rows
        .map((r) => `| \`${r.name}\`${r.required ? ' (required)' : ''} | \`${r.type}\` | ${r.default ? `\`${r.default}\`` : '—'} | ${r.description} |`)
        .join('\n')}`
    case 'table':
      return `| ${b.head.join(' | ')} |\n| ${b.head.map(() => '---').join(' | ')} |\n${b.rows.map((r) => `| ${r.join(' | ')} |`).join('\n')}`
    case 'components':
      return CATALOG.map((p) => `- [${p.title}](${p.path}): ${p.description}`).join('\n')
    case 'glass':
      return GLASS.map(({ page, glass }) => `- [${page.title}](${page.path}): ${strip(glass.text)}`).join('\n')
    case 'related':
      return `Related: ${b.slugs.map((s) => `[${pageByPath(s)?.title ?? s}](${s})`).join(', ')}`
  }
}

export function pageMarkdown(page: Page): string {
  const item = page.registry ? registryItem(page.registry) : undefined
  const meta = item ? `\n\nStatus: ${item.status} · Version ${item.version} · Platforms: ${item.platforms.join(', ')}` : ''
  const hero = page.hero ? `\n\n${blockMarkdown({ type: 'demo', id: page.hero })}` : ''
  return `# ${page.title}\n\n${page.description}${meta}${hero}\n\n${page.blocks.map(blockMarkdown).join('\n\n')}\n`
}

export function llmsTxt(origin: string): string {
  const lines = [`# ${SITE_NAME}`, '', `> ${TAGLINE} An open-source, mobile-first UI toolkit for Flutter: semantic tokens, utility styling, spring motion and source-owned components. Version ${VERSION} (preview, unpublished).`, '']
  for (const g of GROUPS) {
    lines.push(`## ${g.title}`, '')
    for (const p of PAGES.filter((x) => x.group === g.id)) lines.push(`- [${p.title}](${origin}${markdownPath(p)}): ${p.description}`)
    lines.push('')
  }
  lines.push('## Optional', '', `- [Full docs](${origin}/llms-full.txt)`, `- [Source](${REPO_URL})`, '')
  return lines.join('\n')
}

export const llmsFullTxt = () => [`# ${SITE_NAME} documentation (${VERSION})`, '', ...PAGES.map(pageMarkdown)].join('\n\n---\n\n')

/** Everything the search dialog can find: pages and their headings. */
export const SEARCH = PAGES.flatMap((p) => [
  { title: p.title, path: p.path, hash: '', group: GROUPS.find((g) => g.id === p.group)!.title, text: p.description },
  ...headings(p).map((h) => ({ title: h.text, path: p.path, hash: h.id, group: p.title, text: '' })),
])
