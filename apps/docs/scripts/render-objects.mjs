// Renders the homepage's 3D objects to public/home/<name>.webp (480 × 480, transparent).
//
// Every object is modelled below in code and path traced with three.js physical materials, so the
// images are Aero's own. three.js is only needed here: install it outside the site's dependencies.
//
//   mkdir -p /tmp/aero-render && cd /tmp/aero-render && npm init -y
//   npm i three@0.178.0 three-gpu-pathtracer@0.0.23 three-mesh-bvh@0.9.1
//   cd <repo>/apps/docs && THREE_DIR=/tmp/aero-render node scripts/render-objects.mjs [name …]
//
// Needs Chrome with a GPU, and `cwebp` on the PATH. SAMPLES=60 gives a quick, noisy look; OUT=<dir>
// writes elsewhere.
import { execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

import { chromium } from 'playwright-core'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const modules = process.env.THREE_DIR && join(resolve(process.env.THREE_DIR), 'node_modules')
if (!modules) throw new Error('Set THREE_DIR to a folder with three installed (see the top of this file).')
const out = resolve(process.env.OUT ?? join(root, 'public/home'))
const samples = Number(process.env.SAMPLES ?? 700)
const ALL = ['plane', 'spring', 'check', 'toggle', 'cubes', 'roller']
const names = process.argv.slice(2).length ? process.argv.slice(2) : ALL

/** Runs in the browser. */
async function studio() {
  const THREE = await import('three')
  const { RoundedBoxGeometry } = await import('three/addons/geometries/RoundedBoxGeometry.js')
  const { mergeVertices, toCreasedNormals } = await import('three/addons/utils/BufferGeometryUtils.js')
  const { TessellateModifier } = await import('three/addons/modifiers/TessellateModifier.js')
  const { WebGLPathTracer } = await import('three-gpu-pathtracer')
  const V = (x, y, z) => new THREE.Vector3(x, y, z)
  const SIZE = 1200

  // Studio: a bright room with softboxes, as an equirectangular light map. Direction, half-size, power.
  const cards = [
    { dir: [-0.45, 0.85, 0.5], w: 0.55, h: 0.4, power: 9 }, // key, high front left
    { dir: [1, 0.25, 0.25], w: 0.16, h: 0.8, power: 7 }, // tall strip, right
    { dir: [-1, 0.1, -0.1], w: 0.14, h: 0.7, power: 4 }, // tall strip, left
    { dir: [0.35, 0.6, -1], w: 0.7, h: 0.22, power: 6 }, // rim, behind
  ]
  function lightMap() {
    const w = 1024, h = 512, data = new Float32Array(w * h * 4)
    const lights = cards.map((c) => {
      const d = V(...c.dir).normalize()
      const right = V(0, 1, 0).cross(d).normalize()
      return { ...c, d, right, up: d.clone().cross(right) }
    })
    const p = V(0, 0, 0)
    for (let y = 0; y < h; y++)
      for (let x = 0; x < w; x++) {
        const phi = ((x + 0.5) / w - 0.5) * Math.PI * 2
        const lat = ((y + 0.5) / h - 0.5) * Math.PI
        p.set(Math.cos(lat) * Math.cos(phi), Math.sin(lat), Math.cos(lat) * Math.sin(phi))
        // Soft vertical falloff: pale ceiling, darker horizon, white table bounce.
        let v = 0.16 + 0.42 * Math.max(0, p.y) ** 1.2 + 0.3 * Math.max(0, -p.y)
        for (const l of lights) {
          const f = p.dot(l.d)
          if (f <= 0) continue
          const u = Math.abs(p.dot(l.right) / f) / l.w, t = Math.abs(p.dot(l.up) / f) / l.h
          const edge = (u ** 6 + t ** 6) ** (1 / 6)
          v += l.power * (1 - THREE.MathUtils.smoothstep(edge, 0.82, 1.05))
        }
        const i = (y * w + x) * 4
        data[i] = v
        data[i + 1] = v
        data[i + 2] = v * 1.02
        data[i + 3] = 1
      }
    const t = new THREE.DataTexture(data, w, h, THREE.RGBAFormat, THREE.FloatType)
    t.mapping = THREE.EquirectangularReflectionMapping
    t.minFilter = t.magFilter = THREE.LinearFilter
    t.wrapS = THREE.RepeatWrapping
    t.needsUpdate = true
    return t
  }

  const lacquer = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.32, clearcoat: 1, clearcoatRoughness: 0.03, ...o })
  const chrome = (o = {}) => new THREE.MeshPhysicalMaterial({ color: '#dfe3ea', metalness: 1, roughness: 0.09, ...o })
  const glass = (color, distance, o = {}) =>
    new THREE.MeshPhysicalMaterial({ color: '#ffffff', transmission: 1, ior: 1.48, roughness: 0.02, attenuationColor: new THREE.Color(color), attenuationDistance: distance, clearcoat: 1, clearcoatRoughness: 0.02, ...o })
  const mesh = (g, m) => new THREE.Mesh(g, m)
  const smooth = (g, angle = 0.7) => {
    g.deleteAttribute('uv')
    g.deleteAttribute('normal')
    const c = toCreasedNormals(mergeVertices(g, 1e-4), angle)
    // Drop slivers: a triangle without area has no normal and renders black.
    const p = c.attributes.position, n = c.attributes.normal, keep = { p: [], n: [] }, [a, b, d] = [V(0, 0, 0), V(0, 0, 0), V(0, 0, 0)]
    for (let i = 0; i < p.count; i += 3) {
      a.fromBufferAttribute(p, i)
      b.fromBufferAttribute(p, i + 1).sub(a)
      d.fromBufferAttribute(p, i + 2).sub(a)
      if (b.cross(d).length() < 1e-9) continue
      for (let j = i * 3; j < i * 3 + 9; j++) {
        keep.p.push(p.array[j])
        keep.n.push(n.array[j])
      }
    }
    const out = new THREE.BufferGeometry()
    out.setAttribute('position', new THREE.Float32BufferAttribute(keep.p, 3))
    out.setAttribute('normal', new THREE.Float32BufferAttribute(keep.n, 3))
    return out
  }

  /** A closed shape through 2D points, corners rounded by r. */
  function rounded(points, r) {
    const s = new THREE.Shape(), n = points.length
    points.forEach((p, i) => {
      const u = points[(i + n - 1) % n].clone().sub(p), v = points[(i + 1) % n].clone().sub(p)
      const cut = r / Math.tan(Math.acos(u.dot(v) / u.length() / v.length()) / 2) // sharp corners start earlier
      const a = u.setLength(cut).add(p), b = v.setLength(cut).add(p)
      if (i) s.lineTo(a.x, a.y)
      else s.moveTo(a.x, a.y)
      s.quadraticCurveTo(p.x, p.y, b.x, b.y)
    })
    s.closePath()
    return s
  }
  const box = (w, h, r) => {
    const s = new THREE.Shape(), x = w / 2, y = h / 2
    s.moveTo(-x + r, -y).lineTo(x - r, -y).absarc(x - r, -y + r, r, -Math.PI / 2, 0)
    s.lineTo(x, y - r).absarc(x - r, y - r, r, 0, Math.PI / 2)
    s.lineTo(-x + r, y).absarc(-x + r, y - r, r, Math.PI / 2, Math.PI)
    s.lineTo(-x, -y + r).absarc(-x + r, -y + r, r, Math.PI, Math.PI * 1.5)
    return s
  }
  const slab = (shape, depth, bevel, segments = 14, inset = bevel) => {
    const g = new THREE.ExtrudeGeometry(shape, { depth: depth - 2 * bevel, bevelEnabled: true, bevelThickness: bevel, bevelSize: inset, bevelOffset: -inset, bevelSegments: segments, curveSegments: 48 })
    g.translate(0, 0, -depth / 2 + bevel)
    return smooth(g)
  }
  /** A thick triangular panel through three points in space, bowed a little so light slides across it. */
  function panel(a, b, c, thick, r, bow = 0) {
    const x = b.clone().sub(a).normalize(), z = x.clone().cross(c.clone().sub(a)).normalize(), y = z.clone().cross(x)
    const flat = [a, b, c].map((p) => new THREE.Vector2(p.clone().sub(a).dot(x), p.clone().sub(a).dot(y)))
    let g = slab(rounded(flat, r), thick, thick * 0.48, 10, thick * 0.3)
    if (bow) {
      g = new TessellateModifier(0.12, 9).modify(g)
      const p = g.attributes.position, n = g.attributes.normal, len = flat[1].length(), q = V(0, 0, 0)
      for (let i = 0; i < p.count; i++) {
        const along = p.getX(i) / len, across = p.getY(i)
        p.setZ(i, p.getZ(i) + bow * (4 * along * (1 - along) + 0.9 * across * across))
        // Lean the normal by the slope of that curve.
        q.fromBufferAttribute(n, i)
        q.x -= (q.z * bow * 4 * (1 - 2 * along)) / len
        q.y -= q.z * bow * 1.8 * across
        n.setXYZ(i, ...q.normalize())
      }
    }
    g.applyMatrix4(new THREE.Matrix4().makeBasis(x, y, z).setPosition(a))
    return g
  }

  const objects = {
    // Aero: a paper plane, folded from thick lacquered card.
    plane() {
      const g = new THREE.Group()
      const t = 0.1
      const wing = lacquer('#1a66ff', { roughness: 0.22 }), fold = lacquer('#0d49e0', { roughness: 0.22 })
      for (const s of [-1, 1]) {
        const nose = V(-s * 0.05, 0, 2.5) // past the middle, so the two halves meet in one tip
        g.add(mesh(panel(nose, V(s * 1.75, 0.34, -1.65), V(s * 0.2, 0, -1.3), t, 0.09, s * 0.13), wing))
        g.add(mesh(panel(nose, V(s * 0.2, 0, -1.3), V(s * 0.03, -0.95, -1.5), t, 0.09), fold))
      }
      g.rotation.set(0.8, 0, -0.35)
      return { group: g, tilt: 2.4 }
    },
    // Motion: a lacquered coil spring with ground ends.
    spring() {
      class Coil extends THREE.Curve {
        getPoint(t, p = V(0, 0, 0)) {
          const turns = 4.7, e = 0.17
          // The first and last turns lie almost flat, as on a real compression spring.
          const s = (x) => (x < e ? 0.3 * (x / e) ** 2 * e : x > 1 - e ? 1 - 2 * e * 0.85 - 0.3 * ((1 - x) / e) ** 2 * e + 0 : null)
          const lo = 0.3 * e, hi = 1 - 2 * e * 0.85 - 0.3 * e
          const k = (t - e) / (1 - 2 * e), ease = k * k * (3 - 2 * k)
          const y = s(t) ?? lo + (hi - lo) * (0.82 * k + 0.18 * ease)
          const a = t * turns * Math.PI * 2
          return p.set(Math.cos(a), (y - 0.36) * 3.9, Math.sin(a))
        }
      }
      const curve = new Coil(), g = new THREE.Group(), m = lacquer('#ff6200', { roughness: 0.28 })
      g.add(mesh(new THREE.TubeGeometry(curve, 900, 0.23, 40), m))
      for (const t of [0, 1]) {
        const cap = mesh(new THREE.SphereGeometry(0.23, 40, 24), m)
        cap.position.copy(curve.getPoint(t))
        g.add(cap)
      }
      g.rotation.set(0.42, 0.5, 0)
      return { group: g, tilt: -0.42 }
    },
    // Tested: a checkbox cast in glass.
    check() {
      const g = new THREE.Group()
      g.add(mesh(slab(box(2.5, 2.5, 0.82), 0.74, 0.3, 22), glass('#4fa80c', 0.34)))
      // A pale core behind the glass sends the light back through it.
      const core = mesh(slab(box(2.1, 2.1, 0.66), 0.16, 0.07, 8), new THREE.MeshPhysicalMaterial({ color: '#cfeaa0', roughness: 0.6 }))
      core.position.z = -0.2
      g.add(core)
      const w = 0.17, pts = [[-0.62, 0.02], [-0.18, -0.44], [0.66, 0.46]].map(([x, y]) => new THREE.Vector2(x, y))
      const line = new THREE.CurvePath()
      line.add(new THREE.LineCurve3(V(pts[0].x, pts[0].y, 0), V(pts[1].x, pts[1].y, 0)))
      line.add(new THREE.LineCurve3(V(pts[1].x, pts[1].y, 0), V(pts[2].x, pts[2].y, 0)))
      const white = lacquer('#ffffff', { roughness: 0.4 })
      for (const c of line.curves) {
        const len = c.getLength(), cap = mesh(new THREE.CapsuleGeometry(w, len, 24, 48), white)
        cap.position.copy(c.getPoint(0.5)).setZ(0.4)
        cap.quaternion.setFromUnitVectors(V(0, 1, 0), c.getTangent(0).normalize())
        cap.scale.z = 1
        g.add(cap)
      }
      g.rotation.set(-0.42, -0.5, 0, 'YXZ')
      return { group: g, tilt: 0.12 }
    },
    // Components: a switch, on.
    toggle() {
      const g = new THREE.Group()
      const ring = box(3.7, 2, 1)
      ring.holes.push(box(3.24, 1.54, 0.77))
      g.add(mesh(slab(ring, 0.74, 0.1, 12), lacquer('#287bff')))
      const floor = mesh(slab(box(3.5, 1.8, 0.9), 0.3, 0.04, 4), lacquer('#1560e0', { roughness: 0.25 }))
      floor.position.z = -0.2
      g.add(floor)
      // The thumb: a soft-edged puck, turned on a lathe.
      const r = 0.68, h = 0.72, e = 0.2, profile = [new THREE.Vector2(0, 0), new THREE.Vector2(r - e, 0)]
      for (let i = 1; i <= 16; i++) profile.push(new THREE.Vector2(r - e + e * Math.sin((i / 16) * Math.PI / 2), e - e * Math.cos((i / 16) * Math.PI / 2)))
      for (let i = 0; i <= 24; i++) {
        const a = (i / 24) * Math.PI / 2
        profile.push(new THREE.Vector2(r - e + e * Math.cos(a), h - e + e * Math.sin(a)))
      }
      profile.push(new THREE.Vector2(0, h - 0.05))
      const thumb = mesh(new THREE.LatheGeometry(profile, 128), lacquer('#ffffff', { roughness: 0.25 }))
      thumb.rotation.x = Math.PI / 2
      thumb.position.set(0.85, 0, -0.03)
      g.add(thumb)
      g.rotation.set(-0.72, -0.38, 0, 'YXZ')
      return { group: g, tilt: 0.2 }
    },
    // Registry: blocks you stack yourself.
    cubes() {
      const g = new THREE.Group(), cube = new RoundedBoxGeometry(1.3, 1.3, 1.3, 14, 0.2)
      const put = (m, x, y, z, ry) => {
        const c = mesh(cube, m)
        c.position.set(x, y, z)
        c.rotation.y = ry
        g.add(c)
      }
      put(lacquer('#1556ee'), -0.7, 0, 0.1, 0.08)
      put(lacquer('#ffc414'), 0.72, 0, -0.05, -0.1)
      put(glass('#ff2447', 0.5), 0.02, 1.31, 0.02, 0.42)
      const core = mesh(new RoundedBoxGeometry(0.92, 0.92, 0.92, 10, 0.16), new THREE.MeshPhysicalMaterial({ color: '#ff6a7d', roughness: 0.5 }))
      core.position.set(0.02, 1.31, 0.02)
      core.rotation.y = 0.42
      g.add(core)
      g.rotation.set(0.48, -0.62, 0, 'XYZ')
      return { group: g, tilt: 0 }
    },
    // Styling: a paint roller, freshly loaded.
    roller() {
      const g = new THREE.Group()
      const r = 0.52, l = 2.5, e = 0.16, p = [new THREE.Vector2(0, -l / 2)]
      for (const [y, a0] of [[-l / 2 + e, -Math.PI / 2], [l / 2 - e, 0]])
        for (let i = 0; i <= 16; i++) {
          const a = a0 + (i / 16) * Math.PI / 2
          p.push(new THREE.Vector2(r - e + e * Math.cos(a), y + e * Math.sin(a)))
        }
      p.push(new THREE.Vector2(0, l / 2))
      const sleeve = mesh(new THREE.LatheGeometry(p, 128), lacquer('#ff2f7d', { roughness: 0.25 }))
      sleeve.rotation.z = Math.PI / 2
      g.add(sleeve)
      const wire = new THREE.CurvePath(), at = [V(1.1, 0, 0), V(1.72, 0, 0), V(1.72, -1.02, 0), V(0, -1.02, 0), V(0, -1.9, 0)], bend = 0.2
      let from = at[0]
      for (let i = 1; i < at.length - 1; i++) {
        const a = at[i - 1].clone().sub(at[i]).setLength(bend).add(at[i]), b = at[i + 1].clone().sub(at[i]).setLength(bend).add(at[i])
        wire.add(new THREE.LineCurve3(from, a))
        wire.add(new THREE.QuadraticBezierCurve3(a, at[i], b))
        from = b
      }
      wire.add(new THREE.LineCurve3(from, at.at(-1)))
      g.add(mesh(new THREE.TubeGeometry(wire, 500, 0.085, 32), chrome()))
      const hub = mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.1, 64), chrome())
      hub.rotation.z = Math.PI / 2
      hub.position.x = l / 2 + 0.05
      g.add(hub)
      const h = [[0, 0], [0.17, 0], [0.24, 0.05], [0.26, 0.14], [0.22, 0.4], [0.24, 0.8], [0.3, 1.2], [0.29, 1.45], [0.2, 1.6], [0, 1.64]].map(([x, y]) => new THREE.Vector2(x, -y))
      const grip = new THREE.SplineCurve(h.slice(1)).getPoints(90)
      grip.forEach((q) => (q.x = Math.max(0, q.x)))
      const handle = mesh(smooth(new THREE.LatheGeometry([h[0], ...grip].reverse(), 96), 0.9), lacquer('#1556ee'))
      handle.position.y = -1.62
      g.add(handle)
      g.rotation.set(0.12, -0.5, 0, 'YXZ')
      return { group: g, tilt: -0.5 }
    },
  }

  const env = lightMap()
  window.renderObject = async (name, samples) => {
    const renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true })
    renderer.setSize(SIZE, SIZE, false)
    renderer.setClearColor(0, 0)
    renderer.toneMapping = THREE.NeutralToneMapping
    renderer.toneMappingExposure = 1
    const scene = new THREE.Scene()
    scene.environment = env
    scene.background = null
    const { group, tilt } = objects[name]()
    const holder = new THREE.Group()
    holder.add(group)
    holder.rotation.z = tilt
    scene.add(holder)
    // Centre the object and fit a long lens to it.
    holder.updateMatrixWorld(true)
    const bounds = new THREE.Box3().setFromObject(holder, true)
    holder.position.sub(bounds.getCenter(V(0, 0, 0)))
    const size = bounds.getSize(V(0, 0, 0)), camera = new THREE.PerspectiveCamera(20, 1, 0.1, 100)
    camera.position.set(0, 0, (Math.max(size.x, size.y) * 0.56) / Math.tan(THREE.MathUtils.degToRad(10)) + size.z / 2)
    camera.lookAt(0, 0, 0)
    scene.updateMatrixWorld(true)
    camera.updateMatrixWorld(true)
    const tracer = new WebGLPathTracer(renderer)
    tracer.bounces = 12
    tracer.transmissiveBounces = 12
    tracer.filterGlossyFactor = 0.25
    tracer.tiles.set(2, 2)
    tracer.renderDelay = 0
    tracer.fadeDuration = 0
    tracer.minSamples = 1
    tracer.rasterizeScene = false
    tracer.dynamicLowRes = false
    tracer.setScene(scene, camera)
    while (tracer.samples < samples) {
      tracer.renderSample()
      await new Promise((r) => setTimeout(r))
    }
    // Trim to the object, then centre it in a square with a small margin.
    const src = document.createElement('canvas')
    src.width = src.height = SIZE
    const sc = src.getContext('2d')
    sc.drawImage(renderer.domElement, 0, 0)
    const px = sc.getImageData(0, 0, SIZE, SIZE).data
    let x0 = SIZE, y0 = SIZE, x1 = 0, y1 = 0
    for (let y = 0; y < SIZE; y++)
      for (let x = 0; x < SIZE; x++)
        if (px[(y * SIZE + x) * 4 + 3] > 12) {
          x0 = Math.min(x0, x)
          x1 = Math.max(x1, x)
          y0 = Math.min(y0, y)
          y1 = Math.max(y1, y)
        }
    const side = Math.max(x1 - x0, y1 - y0) * 1.03, dst = document.createElement('canvas')
    dst.width = dst.height = 960
    const dc = dst.getContext('2d')
    dc.imageSmoothingQuality = 'high'
    dc.drawImage(src, (x0 + x1 - side) / 2, (y0 + y1 - side) / 2, side, side, 0, 0, 960, 960)
    renderer.dispose()
    return dst.toDataURL('image/png')
  }
  document.title = 'ready'
}

const types = { js: 'text/javascript', html: 'text/html' }
const page$ = `<!doctype html><script type="importmap">${JSON.stringify({
  imports: {
    three: '/three/build/three.module.js',
    'three/addons/': '/three/examples/jsm/',
    'three/examples/jsm/': '/three/examples/jsm/',
    'three-mesh-bvh': '/three-mesh-bvh/build/index.module.js',
    'three-gpu-pathtracer': '/three-gpu-pathtracer/build/index.module.js',
  },
})}</script><script type="module">(${studio})().catch((e) => { document.title = 'failed'; throw e })</script>`
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname
  if (path === '/') return res.writeHead(200, { 'content-type': types.html }).end(page$)
  try {
    const file = join(modules, path)
    if (!file.startsWith(modules)) throw new Error('outside')
    const body = readFileSync(file)
    res.writeHead(200, { 'content-type': types.js }).end(body)
  } catch {
    res.writeHead(404).end()
  }
})
await new Promise((r) => server.listen(0, '127.0.0.1', r))

const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--enable-gpu', '--ignore-gpu-blocklist', ...(process.platform === 'darwin' ? ['--use-angle=metal'] : [])] })
try {
  const page = await browser.newPage()
  page.on('pageerror', (e) => console.error(e.message))
  page.on('console', (m) => m.type() === 'error' && console.error(m.text().slice(0, 600)))
  await page.goto(`http://127.0.0.1:${server.address().port}/`)
  await page.waitForFunction(() => document.title === 'ready' || document.title === 'failed')
  if ((await page.title()) === 'failed') throw new Error('three.js did not load')
  mkdirSync(out, { recursive: true })
  // The tracer's very first scene comes out black (its light map is not on the GPU yet): spend one.
  await page.evaluate((n) => window.renderObject(n, 2), names[0])
  for (const name of names) {
    const start = Date.now()
    const url = await page.evaluate(([n, s]) => window.renderObject(n, s), [name, samples])
    const png = join(tmpdir(), `aero-${name}.png`)
    writeFileSync(png, Buffer.from(url.split(',')[1], 'base64'))
    execFileSync('cwebp', ['-quiet', '-q', '88', '-alpha_q', '95', '-m', '6', '-resize', '480', '480', png, '-o', join(out, `${name}.webp`)])
    rmSync(png)
    console.log(`${name}.webp  ${((Date.now() - start) / 1000).toFixed(0)}s`)
  }
} finally {
  await browser.close()
  server.close()
}
