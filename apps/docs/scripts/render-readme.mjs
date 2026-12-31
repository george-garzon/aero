// Draws the image at the top of the repository's README.
//
//   node scripts/render-readme.mjs   # writes docs/readme-hero.webp
//
// The phones show real captures of the showcase (scripts/capture-screens.mjs).
// Needs Google Chrome, and `cwebp` on the PATH.
import { execFileSync } from 'node:child_process'
import { readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

import { chromium } from 'playwright-core'

const docs = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const out = resolve(docs, '../../docs/readme-hero.webp')
const data = (file, type) => `data:${type};base64,${readFileSync(join(docs, file)).toString('base64')}`

const keys = [['left', 150, 32], ['left', 208, 62], ['left', 286, 62], ['right', 236, 100]]
  .map(([side, top, height]) => `<span class="iphone-key" data-side="${side}" style="top:calc(${top} * var(--pt));height:calc(${height} * var(--pt))"></span>`)
  .join('')
// The same frame as src/site/iphone.tsx.
const phone = (screen) => `<div class="iphone" id="${screen}"><div class="iphone-body">${keys}<div class="iphone-screen">
  <img src="${data(`public/home/screens/${screen}.webp`, 'image/webp')}">
  <div class="iphone-status"><span>9:41</span><svg viewBox="0 0 66 13" fill="currentColor"><rect y="8" width="3" height="5" rx="1"/><rect x="4.7" y="5.5" width="3" height="7.5" rx="1"/><rect x="9.4" y="3" width="3" height="10" rx="1"/><rect x="14.1" y=".5" width="3" height="12.5" rx="1"/><path d="M31 2.2c2.4 0 4.6.9 6.3 2.5l1.2-1.3A11 11 0 0 0 31 .4a11 11 0 0 0-7.5 3l1.2 1.3A9.2 9.2 0 0 1 31 2.2Zm0 4c1.3 0 2.5.5 3.5 1.4l1.2-1.3A7 7 0 0 0 31 4.4a7 7 0 0 0-4.7 1.9l1.2 1.3c1-.9 2.2-1.4 3.5-1.4Zm0 4.2L28.9 9a3.3 3.3 0 0 1 4.2 0L31 12.7Z"/><rect x="43.5" y="1" width="19.5" height="11" rx="3.5" fill="none" stroke="currentColor" stroke-opacity=".4"/><rect x="45.2" y="2.7" width="16.1" height="7.6" rx="2"/><path d="M64.2 4.8v3.4c.8-.3 1.3-.9 1.3-1.7s-.5-1.4-1.3-1.7Z" fill-opacity=".5"/></svg></div>
</div></div></div>`

const html = `<!doctype html><style>
${readFileSync(join(docs, 'src/site/iphone.css'), 'utf8')}
@font-face { font-family: Geist; font-weight: 100 900; src: url(${data('node_modules/@fontsource-variable/geist/files/geist-latin-wght-normal.woff2', 'font/woff2')}) }
* { box-sizing: border-box; margin: 0 }
body { width: 1280px; height: 640px; font-family: Geist; -webkit-font-smoothing: antialiased }
main { position: relative; height: 640px; overflow: hidden; border-radius: 28px; color: #0b1730;
  background: radial-gradient(720px 560px at 74% 62%, #9cc4ff, transparent), linear-gradient(160deg, #f3f7ff, #d6e6ff) }
.copy { position: absolute; left: 72px; top: 0; height: 100%; width: 440px; display: flex; flex-direction: column; justify-content: center }
.copy img { width: 92px; filter: drop-shadow(0 14px 22px rgb(31 111 245 / .3)) }
h1 { margin-top: 26px; font-size: 92px; line-height: 1; font-weight: 650; letter-spacing: -.055em }
p { margin-top: 20px; font-size: 31px; line-height: 1.25; font-weight: 500; letter-spacing: -.025em; color: #3c4d6e }
.iphone { position: absolute; color: #0b0b0c; --iphone-shadow: 0 40px 60px -18px rgb(12 44 110 / .42) }
#progress { width: 262px; left: 526px; top: 122px }
#plan { width: 262px; left: 962px; top: 122px }
#home { width: 306px; left: 722px; top: 52px }
</style><main><div class="copy"><img src="${data('public/favicon.svg', 'image/svg+xml')}"><h1>Aero</h1><p>The mobile-first<br>UI toolkit for Flutter</p></div>
${phone('progress')}${phone('plan')}${phone('home')}</main>`

const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage({ viewport: { width: 1280, height: 640 }, deviceScaleFactor: 2 })
await page.setContent(html)
await page.evaluate(() => Promise.all([document.fonts.ready, ...[...document.images].map((i) => i.decode())]))
const png = join(tmpdir(), 'aero-readme-hero.png')
await page.screenshot({ path: png, omitBackground: true })
await browser.close()
execFileSync('cwebp', ['-quiet', '-q', '90', '-m', '6', '-sharp_yuv', png, '-o', out])
rmSync(png)
