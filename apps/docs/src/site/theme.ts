import { useSyncExternalStore } from 'react'

export type Theme = 'light' | 'dark'
const KEY = 'aero-theme'
const listeners = new Set<() => void>()

const read = (): Theme => (document.documentElement.getAttribute('data-theme') === 'dark' ? 'dark' : 'light')

export function setTheme(t: Theme) {
  document.documentElement.setAttribute('data-theme', t)
  try {
    localStorage.setItem(KEY, t)
  } catch {}
  listeners.forEach((l) => l())
}

/** The current theme. The server renders light; the head script has already set the real one. */
export function useTheme(): Theme {
  return useSyncExternalStore(
    (l) => {
      listeners.add(l)
      return () => listeners.delete(l)
    },
    read,
    () => 'light',
  )
}
