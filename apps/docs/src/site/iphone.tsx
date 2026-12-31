import { useEffect, useRef, useState, type ReactNode } from 'react'

import './iphone.css'

/** The iPhone 18 Pro's screen in points. At 3× that is 1206 × 2622 pixels. */
export const IPHONE = { width: 402, height: 874, safeTop: 62, safeBottom: 34 }

const KEYS = [
  { side: 'left', top: 150, height: 32 },
  { side: 'left', top: 208, height: 62 },
  { side: 'left', top: 286, height: 62 },
  { side: 'right', top: 236, height: 100 },
]

/** An iPhone 18 Pro around whatever is on its screen. It fills the width it is given. */
export function IPhone({ children, className = '' }: { children: ReactNode; className?: string }) {
  return (
    <div className={`iphone ${className}`}>
      <div className="iphone-body">
        {KEYS.map((k) => (
          <span key={k.top} aria-hidden className="iphone-key" data-side={k.side} style={{ top: `calc(${k.top} * var(--pt))`, height: `calc(${k.height} * var(--pt))` }} />
        ))}
        <div className="iphone-screen">
          {children}
          <div aria-hidden className="iphone-status">
            <span>9:41</span>
            <svg viewBox="0 0 66 13" fill="currentColor">
              <rect x="0" y="8" width="3" height="5" rx="1" />
              <rect x="4.7" y="5.5" width="3" height="7.5" rx="1" />
              <rect x="9.4" y="3" width="3" height="10" rx="1" />
              <rect x="14.1" y="0.5" width="3" height="12.5" rx="1" />
              <path d="M31 2.2c2.4 0 4.6.9 6.3 2.5l1.2-1.3A11 11 0 0 0 31 .4a11 11 0 0 0-7.5 3l1.2 1.3A9.2 9.2 0 0 1 31 2.2Zm0 4c1.3 0 2.5.5 3.5 1.4l1.2-1.3A7 7 0 0 0 31 4.4a7 7 0 0 0-4.7 1.9l1.2 1.3c1-.9 2.2-1.4 3.5-1.4Zm0 4.2L28.9 9a3.3 3.3 0 0 1 4.2 0L31 12.7Z" />
              <rect x="43.5" y="1" width="19.5" height="11" rx="3.5" fill="none" stroke="currentColor" strokeOpacity=".4" />
              <rect x="45.2" y="2.7" width="16.1" height="7.6" rx="2" />
              <path d="M64.2 4.8v3.4c.8-.3 1.3-.9 1.3-1.7s-.5-1.4-1.3-1.7Z" fillOpacity=".5" />
            </svg>
          </div>
          <span aria-hidden className="iphone-home" />
        </div>
      </div>
    </div>
  )
}

/** Lays its content out at the phone's real 402 × 874 points, then scales it to the frame. */
export function IPhoneViewport({ children }: { children: ReactNode }) {
  const box = useRef<HTMLDivElement>(null)
  const [scale, setScale] = useState(1)
  useEffect(() => {
    const el = box.current
    if (!el) return
    const watch = new ResizeObserver(() => el.clientWidth && setScale(el.clientWidth / IPHONE.width))
    watch.observe(el)
    return () => watch.disconnect()
  }, [])
  return (
    <div ref={box} className="absolute inset-0">
      <div className="absolute top-0 left-0 origin-top-left" style={{ width: IPHONE.width, height: IPHONE.height, transform: `scale(${scale})` }}>
        {children}
      </div>
    </div>
  )
}
