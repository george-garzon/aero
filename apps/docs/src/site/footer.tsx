import { CATALOG, PAGES, REPO_URL, TAGLINE, VERSION } from '@/content'

import { Rivets, Wordmark, column } from './chrome'
import { Link } from './router'

export function Footer() {
  const head = 'pb-3 text-caption font-medium text-foreground'
  const link = 'text-ui text-muted-foreground transition-colors duration-150 hover:text-foreground'
  return (
    <footer className="w-full border-t border-rail">
      <div className={`${column} grid grid-cols-2 gap-10 px-6 pt-14 pb-10 sm:px-10 lg:grid-cols-[1.4fr_1fr_1fr_1fr]`}>
        <Rivets />
        <div className="col-span-2 flex flex-col items-start gap-4 lg:col-span-1">
          <Wordmark />
          <p className="max-w-[30ch] text-ui leading-relaxed text-muted-foreground">{TAGLINE} An open-source, mobile-first UI toolkit for Flutter.</p>
          <Link to="/changelog" className="press inline-flex h-7 items-center gap-2 rounded-full border border-border px-3 text-caption text-muted-foreground hover:text-foreground">
            <span aria-hidden className="size-1.5 rounded-full bg-ok" />
            <span className="font-mono">v{VERSION}</span>
          </Link>
        </div>
        <nav aria-label="Docs" className="flex flex-col gap-2">
          <p className={head}>Docs</p>
          {PAGES.filter((p) => p.group === 'start' || p.group === 'guides').slice(0, 6).map((p) => (
            <Link key={p.path} to={p.path} className={link}>{p.title}</Link>
          ))}
        </nav>
        <nav aria-label="Components" className="flex flex-col gap-2">
          <p className={head}>Components</p>
          {CATALOG.map((p) => (
            <Link key={p.path} to={p.path} className={link}>{p.title}</Link>
          ))}
        </nav>
        <nav aria-label="Resources" className="flex flex-col gap-2">
          <p className={head}>Resources</p>
          <Link to="/changelog" className={link}>Changelog</Link>
          <Link to="/docs/cli" className={link}>CLI</Link>
          <a href="/llms.txt" className={link}>llms.txt</a>
          <a href={REPO_URL} target="_blank" rel="noreferrer" className={link}>GitHub</a>
        </nav>
      </div>
      <div className="border-t border-rail">
        <div className={`${column} flex flex-wrap items-center justify-between gap-3 px-6 py-5 text-caption text-faint sm:px-10`}>
          <Rivets />
          <p>MIT licensed. Fictional data in every example.</p>
          <p className="font-mono">Flutter · Dart · React docs</p>
        </div>
      </div>
    </footer>
  )
}
