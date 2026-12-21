# Aero docs

The documentation website: React 19, Vite, Tailwind CSS v4, prerendered to static HTML. React is only the docs layer; Aero itself is Flutter.

## Commands

Run from `apps/docs` (Node 22+, pnpm 10):

| Command | What it does |
| --- | --- |
| `pnpm install` | Install dependencies. |
| `pnpm dev` | Dev server at http://localhost:5173. |
| `pnpm build` | Static site in `dist/`: every route prerendered, plus `llms.txt`, `llms-full.txt`, `/docs/*.md`, `/r/<id>.json`, `sitemap.xml`, `robots.txt`, `404.html`. |
| `pnpm typecheck` | TypeScript, no emit. |
| `pnpm preview:flutter` | `flutter build web` of `apps/showcase` with base href `/preview/` and bundled CanvasKit, copied to `public/preview/` (gitignored). Needed for live previews; without it they show a "not built" notice. |
| `pnpm smoke` | Builds must exist. Serves `dist/`, opens every route at 390/834/1440 px in light and dark in the local Edge (`BROWSER=chrome` for Chrome), fails on console errors, hydration errors, horizontal overflow and broken internal links, exercises navigation, search, theme and the live preview, and writes screenshots to `screenshots/`. |

Full build with previews: `pnpm preview:flutter && pnpm build`.

## Sources of truth

- Page content: `src/content/*.ts` (typed blocks). Pages, Markdown, `llms*.txt` and search all read it.
- Component metadata and install commands: `../../registry/registry.json`.
- Code tabs: the checked-in Dart demo files under `../showcase/lib/`, read verbatim by `scripts/generate.mjs` (the id → file map lives there). A missing file fails the build.

## Live previews

`/preview/index.html?demo=<id>&theme=light|dark&preset=minimal|native&platform=ios|android&embed=1`. A page's hero preview starts on load; the others start on demand with Run. One runs at a time. The page posts `{source:'aero-docs', type:'aero:theme', theme}` to the iframe (same origin only) after it receives `{source:'aero-preview', type:'aero:ready', demo}`.

## Hosting

Any static host. Each route is written both as `route/index.html` and `route.html`. Set `SITE_ORIGIN=https://…` at build time to emit absolute canonical URLs, sitemap entries and `llms.txt` links once the domain is known.

Docker / Coolify: `apps/docs/Dockerfile` (build context: the repo root) builds the Flutter previews and the site and serves `dist/` with nginx (`apps/docs/nginx.conf`). On Coolify, use the Docker Compose build pack with `docker-compose.coolify.yml`; set `SITE_ORIGIN` as an environment variable (it is passed as a build arg).
