// Builds the showcase for the web and puts it where the docs serve live previews: /preview/.
// Bundles CanvasKit locally (--no-web-resources-cdn), so previews make no third-party requests.
import { spawnSync } from 'node:child_process'
import { cpSync, existsSync, rmSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const showcase = resolve(root, '../showcase')
const flutter = process.platform === 'win32' ? 'flutter.bat' : 'flutter'

const r = spawnSync(flutter, ['build', 'web', '--release', '--base-href', '/preview/', '--no-web-resources-cdn'], { cwd: showcase, stdio: 'inherit', shell: process.platform === 'win32' })
if (r.status !== 0) {
  console.error('[aero docs] flutter build web failed; previews will show the "not built" fallback.')
  process.exit(r.status ?? 1)
}
const out = join(showcase, 'build/web')
if (!existsSync(join(out, 'flutter_bootstrap.js'))) {
  console.error(`[aero docs] ${out} has no flutter_bootstrap.js`)
  process.exit(1)
}
const dest = join(root, 'public/preview')
rmSync(dest, { recursive: true, force: true })
cpSync(out, dest, { recursive: true })
console.log(`[aero docs] copied ${out} → public/preview. Run pnpm build (or pnpm dev) to serve it.`)
