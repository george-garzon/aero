import { createContext, useCallback, useContext, useEffect, useState, type AnchorHTMLAttributes, type MouseEvent, type ReactNode } from 'react'

// A tiny router: the site is a set of static pages, so all it needs is the current path,
// pushState navigation and link interception. The server renders the same tree from a URL.

export const normalize = (path: string) => (path.length > 1 ? path.replace(/\/+$/, '') : path) || '/'

type Router = { path: string; navigate: (to: string) => void }
const Ctx = createContext<Router>({ path: '/', navigate: () => {} })

export const useRouter = () => useContext(Ctx)

/** Files served as-is (llms.txt, Markdown, JSON, the Flutter preview) are never routed. */
export const isDocument = (href: string) => /\.(txt|md|json|xml)$/.test(href.split(/[?#]/)[0]) || href.startsWith('/preview')

export function RouterProvider({ initial, children }: { initial: string; children: ReactNode }) {
  const [path, setPath] = useState(() => normalize(initial))

  useEffect(() => {
    const onPop = () => setPath(normalize(location.pathname))
    addEventListener('popstate', onPop)
    return () => removeEventListener('popstate', onPop)
  }, [])

  const navigate = useCallback((to: string) => {
    const url = new URL(to, location.href)
    const next = normalize(url.pathname)
    if (next === normalize(location.pathname) && url.hash) {
      history.pushState(null, '', url.pathname + url.hash)
      document.getElementById(url.hash.slice(1))?.scrollIntoView()
      return
    }
    history.pushState(null, '', url.pathname + url.hash)
    setPath(next)
    requestAnimationFrame(() => {
      const target = url.hash ? document.getElementById(url.hash.slice(1)) : null
      if (target) target.scrollIntoView()
      else scrollTo({ top: 0 })
      // Move focus to the new page for keyboard and screen-reader users.
      document.getElementById('content')?.focus({ preventScroll: true })
    })
  }, [])

  return <Ctx.Provider value={{ path, navigate }}>{children}</Ctx.Provider>
}

type LinkProps = AnchorHTMLAttributes<HTMLAnchorElement> & { to: string }

export function Link({ to, onClick, ...rest }: LinkProps) {
  const { navigate, path } = useRouter()
  const internal = to.startsWith('/') && !isDocument(to)
  const handle = (e: MouseEvent<HTMLAnchorElement>) => {
    onClick?.(e)
    if (e.defaultPrevented || !internal || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return
    e.preventDefault()
    navigate(to)
  }
  const current = internal && normalize(to.split('#')[0]) === path
  return <a href={to} onClick={handle} aria-current={current ? 'page' : undefined} {...rest} />
}
