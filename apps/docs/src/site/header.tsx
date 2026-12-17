import { useEffect, useState } from 'react'

import { CATALOG, GROUPS, PAGES, REPO_URL, VERSION } from '@/content'

import { Wordmark, column } from './chrome'
import { Close, GitHub, Menu, Moon, Search, Sun } from './icons'
import { Link, useRouter } from './router'
import { SearchDialog } from './search'
import { setTheme, useTheme } from './theme'

function ThemeToggle() {
  const theme = useTheme()
  return (
    <button
      type="button"
      onClick={() => setTheme(theme === 'dark' ? 'light' : 'dark')}
      aria-label={theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme'}
      className="press inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground"
    >
      <Sun className="dark:hidden" />
      <Moon className="hidden dark:block" />
    </button>
  )
}

const navItem = (on: boolean) =>
  `press inline-flex h-8 items-center rounded-lg px-3 text-ui ${on ? 'font-medium text-foreground' : 'text-muted-foreground hover:bg-muted hover:text-foreground'}`

export function Header() {
  const { path } = useRouter()
  const [search, setSearch] = useState(false)
  const [menu, setMenu] = useState(false)

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault()
        setSearch((s) => !s)
      }
    }
    addEventListener('keydown', onKey)
    return () => removeEventListener('keydown', onKey)
  }, [])
  useEffect(() => setMenu(false), [path])

  const section = path.startsWith('/docs/components') ? 'components' : path === '/docs/ai-agents' ? 'ai' : path.startsWith('/docs') ? 'docs' : null

  return (
    <header className="sticky top-0 z-40 border-b border-rail bg-background/85 backdrop-blur-md">
      <a href="#content" className="sr-only focus:not-sr-only focus:absolute focus:top-3 focus:left-3 focus:z-50 focus:rounded-lg focus:bg-foreground focus:px-3 focus:py-2 focus:text-background">
        Skip to content
      </a>
      <div className={`${column} flex h-14 items-center gap-2 px-4 sm:px-5`}>
        <Link to="/" aria-label="Aero home" className="flex items-center text-foreground">
          <Wordmark />
        </Link>
        <Link to="/changelog" className="hidden font-mono text-micro text-faint hover:text-foreground sm:inline">
          v{VERSION.split('-')[0].split('.').slice(0, 2).join('.')} · Preview
        </Link>
        <nav aria-label="Main" className="ml-6 hidden items-center gap-0.5 md:flex">
          <Link to="/docs" className={navItem(section === 'docs')}>Docs</Link>
          <Link to="/docs/components" className={navItem(section === 'components')}>Components</Link>
          <Link to="/docs/ai-agents" className={navItem(section === 'ai')}>For AI</Link>
        </nav>
        <span className="ml-auto" />
        <button
          type="button"
          onClick={() => setSearch(true)}
          className="press hidden h-8 w-52 items-center gap-2 rounded-lg border border-border px-2.5 text-ui text-faint hover:text-foreground sm:flex"
        >
          <Search width={14} height={14} />
          Search
          <kbd className="ml-auto font-mono text-micro">Ctrl K</kbd>
        </button>
        <button type="button" aria-label="Search" onClick={() => setSearch(true)} className="press inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted sm:hidden">
          <Search />
        </button>
        <a href={REPO_URL} target="_blank" rel="noreferrer" aria-label="Aero on GitHub" className="press inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted hover:text-foreground">
          <GitHub />
        </a>
        <ThemeToggle />
        <button
          type="button"
          aria-label="Open menu"
          aria-expanded={menu}
          onClick={() => setMenu(true)}
          className="press inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted md:hidden"
        >
          <Menu />
        </button>
      </div>
      <SearchDialog open={search} onClose={() => setSearch(false)} />
      {menu && <PhoneMenu onClose={() => setMenu(false)} />}
    </header>
  )
}

/** The phone menu: a sheet from the right with every page. */
function PhoneMenu({ onClose }: { onClose: () => void }) {
  const { path } = useRouter()
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    addEventListener('keydown', onKey)
    document.body.style.overflow = 'hidden'
    return () => {
      removeEventListener('keydown', onKey)
      document.body.style.overflow = ''
    }
  }, [onClose])
  return (
    <div className="fade fixed inset-0 z-50 bg-black/30" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div role="dialog" aria-modal="true" aria-label="Menu" className="sheet-in absolute inset-y-0 right-0 flex w-[min(320px,88vw)] flex-col border-l border-border bg-background">
        <div className="flex h-14 items-center justify-between border-b border-border px-4">
          <Wordmark />
          <button type="button" autoFocus aria-label="Close menu" onClick={onClose} className="press inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:bg-muted">
            <Close />
          </button>
        </div>
        <nav aria-label="Docs" className="flex-1 overflow-y-auto px-3 py-4 text-ui">
          {GROUPS.map((g) => (
            <div key={g.id} className="pb-5">
              <p className="pb-1.5 pl-3 text-caption font-medium text-muted-foreground">{g.title}</p>
              {PAGES.filter((p) => p.group === g.id).map((p) => (
                <Link key={p.path} to={p.path} className={`flex h-10 items-center rounded-lg px-3 ${path === p.path ? 'bg-muted font-medium' : 'text-muted-foreground'}`}>
                  {p.title}
                </Link>
              ))}
            </div>
          ))}
          <p className="pl-3 text-caption text-faint">{CATALOG.length} components available</p>
        </nav>
      </div>
    </div>
  )
}
