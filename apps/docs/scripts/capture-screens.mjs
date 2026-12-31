// Captures the Logbook demo's four screens for the homepage phones,
// at the iPhone 18 Pro's 402 × 874 points and 3×: 1206 × 2622 pixels.
//
//   pnpm preview:flutter && pnpm build && pnpm preview        # a server with the Flutter preview
//   node scripts/capture-screens.mjs [http://localhost:4173]  # writes public/home/screens/*.webp
//   pnpm build                                                # picks the new files up
//
// Needs Chrome, and `cwebp` on the PATH.
import { execFileSync } from 'node:child_process'
import { mkdirSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

import { chromium } from 'playwright-core'

const base = (process.argv[2] ?? 'http://localhost:4173').replace(/\/$/, '')
const out = resolve(dirname(fileURLToPath(import.meta.url)), '../public/home/screens')
mkdirSync(out, { recursive: true })

const browser = await chromium.launch({ channel: 'chrome', headless: true })
try {
  for (const name of ['home', 'session', 'progress', 'plan']) {
    const demo = `logbook-${name}`
    const page = await browser.newPage({ viewport: { width: 402, height: 874 }, deviceScaleFactor: 3, reducedMotion: 'reduce' })
    // The preview tells its parent when the demo is on screen; opened directly, the parent is the page itself.
    await page.addInitScript(() => addEventListener('message', (e) => { if (e.data?.type === 'aero:ready') window.aeroReady = e.data.demo }))
    const res = await page.goto(`${base}/preview/index.html?demo=${demo}&theme=light&preset=logbook&platform=ios&embed=1&safe=62,34`)
    if (!res?.ok()) throw new Error(`${demo}: HTTP ${res?.status()}. Is the Flutter preview built?`)
    await page.waitForSelector('flutter-view, flt-glass-pane', { state: 'attached', timeout: 60_000 })
    await page.waitForFunction((d) => window.aeroReady === d, demo, { timeout: 15_000 }).catch(() => console.warn(`${demo}: no ready message; waiting instead`))
    await page.waitForTimeout(3000) // fonts, entrances and charts settle
    // The embed is transparent: capture it on the app's ground colour.
    await page.addStyleTag({ content: 'html, body { background: #f3f5f7 !important }' })
    const png = join(tmpdir(), `${demo}.png`)
    await page.screenshot({ path: png })
    execFileSync('cwebp', ['-quiet', '-q', '90', '-m', '6', '-sharp_yuv', png, '-o', join(out, `${name}.webp`)])
    rmSync(png)
    await page.close()
    console.log(`${name}.webp`)
  }
} finally {
  await browser.close()
}
