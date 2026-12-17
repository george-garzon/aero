// Renders every route to static HTML and writes the generated files agents and tools read.
import { mkdirSync, readFileSync, rmSync, writeFileSync, existsSync, cpSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const root = resolve(here, '..')
const dist = join(root, 'dist')
// Set SITE_ORIGIN once the domain is known; until then links in llms.txt and the sitemap are root-relative.
const ORIGIN = (process.env.SITE_ORIGIN ?? '').replace(/\/$/, '')

const ssr = await import(pathToFileURL(join(root, 'dist-ssr/entry-server.js')).href)
const template = readFileSync(join(dist, 'index.html'), 'utf8')

const esc = (s) => s.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;')

function write(path, body) {
  const file = join(dist, path)
  mkdirSync(dirname(file), { recursive: true })
  writeFileSync(file, body)
}

for (const route of ssr.ROUTE_PATHS) {
  const { title, description } = ssr.titleFor(route)
  const head = [
    `<title>${esc(title)}</title>`,
    `<meta name="description" content="${esc(description)}" />`,
    `<meta property="og:title" content="${esc(title)}" />`,
    `<meta property="og:description" content="${esc(description)}" />`,
    ORIGIN ? `<link rel="canonical" href="${ORIGIN}${route === '/' ? '/' : route}" />` : '',
    route.startsWith('/docs') ? `<link rel="alternate" type="text/markdown" href="${route === '/docs' ? '/docs/index.md' : route + '.md'}" />` : '',
  ].filter(Boolean).join('\n    ')
  // Function replacers: rendered code samples contain `$&` and `$'`, which a
  // string replacement would expand.
  const html = template.replace('<!--head-->', () => head).replace('<!--app-->', () => ssr.render(route))
  // Both forms, so /docs/button resolves on hosts that map it to /docs/button.html and on those that use /docs/button/index.html.
  if (route === '/') write('index.html', html)
  else {
    write(join(route, 'index.html'), html)
    write(`${route}.html`, html)
  }
}

// 404: the not-found view, for static hosts that serve 404.html.
write('404.html', template.replace('<!--head-->', () => '<title>Not found — Aero</title><meta name="robots" content="noindex" />').replace('<!--app-->', () => ssr.render('/404')))

for (const f of ssr.markdownFiles()) write(f.path, f.body)
const llms = ssr.llms(ORIGIN)
write('llms.txt', llms.short)
write('llms-full.txt', llms.full)
for (const f of ssr.registryFiles()) write(f.path, f.body)

write('robots.txt', `User-agent: *\nAllow: /\n${ORIGIN ? `Sitemap: ${ORIGIN}/sitemap.xml\n` : ''}`)
write(
  'sitemap.xml',
  `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${ssr.ROUTE_PATHS.map((r) => `  <url><loc>${ORIGIN}${r}</loc></url>`).join('\n')}\n</urlset>\n`,
)

// The Flutter web preview, if it was built (pnpm preview:flutter puts it in public/, which Vite already copied).
if (!existsSync(join(dist, 'preview', 'flutter_bootstrap.js'))) {
  const showcase = resolve(root, '../showcase/build/web')
  if (existsSync(join(showcase, 'flutter_bootstrap.js')) && existsSync(join(root, 'public/preview'))) cpSync(showcase, join(dist, 'preview'), { recursive: true })
  else console.warn('[aero docs] No Flutter preview build: previews will show the "not built" fallback. Run pnpm preview:flutter.')
}

rmSync(join(root, 'dist-ssr'), { recursive: true, force: true })
console.log(`[aero docs] prerendered ${ssr.ROUTE_PATHS.length} routes, ${ssr.markdownFiles().length} Markdown pages, llms.txt, sitemap, /r/*.json`)
