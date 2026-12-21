// Browser smoke test of the built site: every route at phone, tablet and desktop widths.
// Fails on console errors, page errors, hydration warnings and broken internal links.
// Uses the locally installed Edge (or Chrome with BROWSER=chrome); nothing is downloaded.
import { spawn } from 'node:child_process'
import { mkdirSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

import { chromium } from 'playwright-core'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const PORT = 4173
const BASE = `http://localhost:${PORT}`
const shots = join(root, 'screenshots')
mkdirSync(shots, { recursive: true })

const server = spawn(process.execPath, [join(root, 'node_modules/vite/bin/vite.js'), 'preview', '--port', String(PORT), '--strictPort'], { cwd: root, stdio: 'pipe' })
const stop = () => server.kill()
process.on('exit', stop)
for (let i = 0; i < 50; i++) {
  try {
    if ((await fetch(BASE)).ok) break
  } catch {}
  await new Promise((r) => setTimeout(r, 200))
}

const sitemap = await (await fetch(`${BASE}/sitemap.xml`)).text()
const routes = [...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1].replace(/^https?:\/\/[^/]+/, ''))
const widths = [
  ['phone', 390, 844],
  ['tablet', 834, 1112],
  ['desktop', 1440, 900],
]
const shotRoutes = new Set(['/', '/docs', '/docs/styling', '/docs/components/button', '/docs/components/bottom-sheet', '/docs/screens/travel-dashboard'])

const browser = await chromium.launch({ channel: process.env.BROWSER === 'chrome' ? 'chrome' : 'msedge', headless: true })
const failures = []
const links = new Set()

for (const theme of ['light', 'dark']) {
  for (const [name, width, height] of widths) {
    const ctx = await browser.newContext({ viewport: { width, height }, colorScheme: theme, reducedMotion: 'reduce' })
    const page = await ctx.newPage()
    const problems = []
    page.on('console', (m) => {
      if (m.type() === 'error' || /hydrat/i.test(m.text())) problems.push(`console ${m.type()}: ${m.text()}`)
    })
    page.on('pageerror', (e) => problems.push(`pageerror: ${e.message}`))
    for (const r of routes) {
      problems.length = 0
      const res = await page.goto(BASE + r, { waitUntil: 'networkidle' })
      if (!res || res.status() !== 200) failures.push(`${r}: HTTP ${res?.status()}`)
      // Overflow sideways is a layout bug on any width.
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth)
      if (overflow > 1) failures.push(`${r} @${name}/${theme}: horizontal overflow ${overflow}px`)
      for (const href of await page.$$eval('a[href^="/"]', (as) => as.map((a) => a.getAttribute('href')))) links.add(href.split('#')[0])
      if (shotRoutes.has(r)) await page.screenshot({ path: join(shots, `${(r === '/' ? 'home' : r.slice(1).replace(/\//g, '_'))}-${name}-${theme}.png`), fullPage: name !== 'desktop' ? false : true })
      for (const p of problems) failures.push(`${r} @${name}/${theme}: ${p}`)
    }
    await ctx.close()
  }
}

// Every internal link resolves.
for (const href of links) {
  const res = await fetch(BASE + href)
  if (res.status !== 200) failures.push(`broken link ${href}: HTTP ${res.status}`)
}

// Interactions: client navigation, search, theme toggle, Code tab.
{
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } })
  const page = await ctx.newPage()
  const errs = []
  page.on('pageerror', (e) => errs.push(e.message))
  await page.goto(BASE + '/docs')
  await page.click('aside nav a[href="/docs/components/tabs"]')
  await page.waitForSelector('h1:has-text("Tabs")')
  if ((await page.title()) !== 'Tabs — Aero') failures.push(`client navigation title: ${await page.title()}`)
  await page.keyboard.press('Control+k')
  await page.waitForSelector('[role="dialog"] input:focus')
  await page.keyboard.type('bottom sheet')
  const first = await page.textContent('#sr-0')
  if (!/Bottom Sheet/.test(first ?? '')) failures.push(`search: first result for "bottom sheet" was "${first}"`)
  await page.keyboard.press('Enter')
  await page.waitForSelector('h1:has-text("Bottom Sheet")')
  const before = await page.getAttribute('html', 'data-theme')
  await page.click('button[aria-label^="Switch to"]')
  if ((await page.getAttribute('html', 'data-theme')) === before) failures.push('theme toggle did nothing')
  await page.click('[role="tab"]:has-text("code") >> nth=0')
  if (!(await page.isVisible('text=showAeroSheet<String>'))) failures.push('Code tab does not show the Dart source')
  await page.click('[role="tab"]:has-text("preview") >> nth=0')
  // The hero preview starts by itself on page load: no Run click.
  await page.waitForTimeout(800)
  const live = await page.$('iframe[title^="Live Flutter preview"]')
  const fallback = await page.isVisible('text=pnpm preview:flutter')
  if (!live && !fallback) failures.push('hero live preview did not start on load (neither the iframe nor the not-built fallback)')
  console.log(`live preview: ${live ? 'iframe started' : 'not built (fallback shown)'}`)
  if (live) {
    // Give the Flutter engine time to boot, then look at what it drew.
    await page.waitForTimeout(8000)
    const frame = await live.contentFrame()
    const booted = frame ? await frame.evaluate(() => !!document.querySelector('flutter-view, flt-glass-pane')) : false
    if (!booted) failures.push('live preview iframe loaded but no Flutter view appeared')
    await (await live.$('xpath=..'))?.screenshot({ path: join(shots, 'live-preview-bottom-sheet.png') })
  }
  for (const e of errs) failures.push(`interaction pageerror: ${e}`)
  await page.screenshot({ path: join(shots, 'interaction-bottom-sheet-dark.png') })
  await ctx.close()
}

await browser.close()
stop()
console.log(`checked ${routes.length} routes × 3 widths × 2 themes, ${links.size} internal links`)
if (failures.length) {
  console.error(`\n${failures.length} problem(s):\n` + failures.map((f) => `  - ${f}`).join('\n'))
  process.exit(1)
}
console.log('smoke: all checks passed')
