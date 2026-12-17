import { useEffect } from 'react'

import { pageByPath, SITE_NAME, TAGLINE } from '@/content'
import { Changelog } from '@/site/changelog'
import { column } from '@/site/chrome'
import { DocArticle, DocsShell } from '@/site/docs'
import { Footer } from '@/site/footer'
import { Header } from '@/site/header'
import { Landing } from '@/site/landing'
import { Link, useRouter } from '@/site/router'

export const ROUTES = ['/', '/changelog']

export function titleFor(path: string) {
  if (path === '/') return { title: `${SITE_NAME} — ${TAGLINE}`, description: 'An open-source, mobile-first UI framework for Flutter: composable styling, fluid animations, native-feeling interactions and carefully crafted components.' }
  if (path === '/changelog') return { title: `Changelog — ${SITE_NAME}`, description: 'What changed in each Aero release.' }
  const page = pageByPath(path)
  if (page) return { title: `${page.title} — ${SITE_NAME}`, description: page.description }
  return { title: `Not found — ${SITE_NAME}`, description: 'This page does not exist.' }
}

function NotFound() {
  return (
    <main id="content" tabIndex={-1} className={`${column} flex min-h-[60vh] flex-col items-center justify-center gap-4 px-6 text-center outline-none`}>
      <p className="font-mono text-caption text-faint">404</p>
      <h1 className="text-[32px] font-semibold tracking-[-0.03em]">This page does not exist.</h1>
      <Link to="/docs" className="text-foreground underline underline-offset-4">Go to the docs</Link>
    </main>
  )
}

export function App() {
  const { path } = useRouter()
  useEffect(() => {
    document.title = titleFor(path).title
  }, [path])
  const page = pageByPath(path)
  return (
    <>
      <Header />
      {path === '/' ? (
        <Landing />
      ) : path === '/changelog' ? (
        <DocsShell>
          <Changelog />
        </DocsShell>
      ) : page ? (
        <DocsShell>
          <DocArticle key={page.path} page={page} />
        </DocsShell>
      ) : (
        <NotFound />
      )}
      <Footer />
    </>
  )
}
