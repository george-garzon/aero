# Third-party notices: Aero docs site (`apps/docs`)

## Liquid Glass UI: layout format and design tokens

- Upstream: https://github.com/bilalgursen/liquid-glass
- Revision consulted: `ce60ac1563d41a28db965233eeb793e6608b7774` (2026-12-12)
- License: MIT, Copyright (c) 2026 Bilal Abdullah Gürşen (full text below)

No upstream source files were copied. All components in `src/` were written for Aero. What was adapted:

- **Page format** (re-implemented in original code): the 1320px column framed by rails with rivets where rails meet full-bleed dividers; the docs shell (248px sticky sidebar, article up to 760px, an "On this page" rail with a sliding marker); the article header (mono group eyebrow, previous/next buttons, Copy page / Markdown / Source); demo-first component pages with Preview/Code tabs on a quiet stage, an install block, a two-column "when to use" grid and a props table.
- **CSS values** in `src/styles.css`: the type scale (`text-micro` … `text-title` sizes and line heights), easing curves, the neutral palette (background, foreground, muted, border, stage, code, rail and node colors in light and dark, with some muted/faint values darkened for contrast), syntax token colors, the `press` utility and the `.rivet` style.

Not used: upstream branding, logo, fonts (Cal Sans), the WebGL glass engine, components, the donation band, sponsors, i18n.

```
MIT License

Copyright (c) 2026 Bilal Abdullah Gürşen

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Fonts

- Geist and Geist Mono (Vercel), via `@fontsource-variable/geist` and `@fontsource-variable/geist-mono` 5.3.1. SIL Open Font License 1.1.
- Google Sans Flex (Google), for the homepage headlines, via `@fontsource-variable/google-sans-flex` 6.0.2. SIL Open Font License 1.1.

## Runtime and build dependencies

React, React DOM (MIT), Vite (MIT), Tailwind CSS (MIT), TypeScript (Apache-2.0), playwright-core (Apache-2.0, smoke tests only; uses the locally installed Edge or Chrome).
