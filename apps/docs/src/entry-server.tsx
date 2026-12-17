import { renderToString } from 'react-dom/server'

import { App, titleFor } from './App'
import sourcesJson from './generated/sources.json'
import { PAGES, llmsFullTxt, llmsTxt, markdownPath, pageMarkdown, REGISTRY } from './content'

const SOURCES = sourcesJson as Record<string, string>
import { RouterProvider } from './site/router'

export const ROUTE_PATHS = ['/', ...PAGES.map((p) => p.path), '/changelog']

export function render(url: string) {
  return renderToString(
    <RouterProvider initial={url}>
      <App />
    </RouterProvider>,
  )
}

export { titleFor }

export const markdownFiles = () => PAGES.map((p) => ({ path: markdownPath(p), body: pageMarkdown(p) }))
export const llms = (origin: string) => ({ short: llmsTxt(origin), full: llmsFullTxt() })

/** Registry items with their file contents, for /r/<id>.json. */
export const registryFiles = () =>
  REGISTRY.items.map((item) => ({
    path: `/r/${item.id}.json`,
    body: JSON.stringify(
      { registry: REGISTRY.name, registryVersion: REGISTRY.version, license: REGISTRY.license, ...item, files: item.files.map((f) => ({ ...f, content: SOURCES[f.source] })) },
      null,
      2,
    ),
  }))
