// Reads the single sources the docs depend on, outside this app, into src/generated/:
//   - registry/registry.json (the component registry manifest)
//   - the checked-in Dart demo files shown verbatim in Code tabs
// Fails loudly if any is missing: the docs must never show a stale or invented snippet.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const repo = resolve(here, '../../..')
const out = resolve(here, '../src/generated')

export const DEMOS = {
  'button-variants': 'apps/showcase/lib/demos/button_variants.dart',
  'button-states': 'apps/showcase/lib/demos/button_states.dart',
  'card-basic': 'apps/showcase/lib/demos/card_basic.dart',
  'tabs-basic': 'apps/showcase/lib/demos/tabs_basic.dart',
  'bottom-sheet-basic': 'apps/showcase/lib/demos/bottom_sheet_basic.dart',
  'area-chart-interactive': 'apps/showcase/lib/demos/area_chart_interactive.dart',
  'area-chart-default': 'apps/showcase/lib/demos/area_chart_default.dart',
  'area-chart-linear': 'apps/showcase/lib/demos/area_chart_linear.dart',
  'area-chart-step': 'apps/showcase/lib/demos/area_chart_step.dart',
  'area-chart-legend': 'apps/showcase/lib/demos/area_chart_legend.dart',
  'area-chart-stacked': 'apps/showcase/lib/demos/area_chart_stacked.dart',
  'area-chart-stacked-expanded': 'apps/showcase/lib/demos/area_chart_stacked_expanded.dart',
  'area-chart-icons': 'apps/showcase/lib/demos/area_chart_icons.dart',
  'area-chart-gradient': 'apps/showcase/lib/demos/area_chart_gradient.dart',
  'area-chart-axes': 'apps/showcase/lib/demos/area_chart_axes.dart',
  'glass-surfaces': 'apps/showcase/lib/demos/glass_surfaces.dart',
  'glass-map': 'apps/showcase/lib/demos/glass_map.dart',
  'badge-variants': 'apps/showcase/lib/demos/badge_variants.dart',
  'switch-settings': 'apps/showcase/lib/demos/switch_settings.dart',
  'checkbox-extras': 'apps/showcase/lib/demos/checkbox_extras.dart',
  'input-form': 'apps/showcase/lib/demos/input_form.dart',
  'skeleton-loading': 'apps/showcase/lib/demos/skeleton_loading.dart',
  'dialog-confirm': 'apps/showcase/lib/demos/dialog_confirm.dart',
  'toast-feedback': 'apps/showcase/lib/demos/toast_feedback.dart',
  'nav-bar-floating': 'apps/showcase/lib/demos/nav_bar_floating.dart',
  'style-utilities': 'apps/showcase/lib/demos/style_utilities.dart',
  'travel-dashboard': 'apps/showcase/lib/screens/travel/travel_dashboard.dart',
}

function fail(msg) {
  console.error(`\n[aero docs] ${msg}\n`)
  process.exit(1)
}

const manifestPath = join(repo, 'registry/registry.json')
if (!existsSync(manifestPath)) fail(`Missing ${manifestPath}. The registry manifest is the source for install commands and component metadata.`)
let registry
try {
  registry = JSON.parse(readFileSync(manifestPath, 'utf8'))
} catch (e) {
  fail(`registry/registry.json is not valid JSON: ${e.message}`)
}
if (!Array.isArray(registry.items)) fail('registry/registry.json has no "items" array.')
for (const item of registry.items) {
  for (const k of ['id', 'type', 'title', 'description', 'version', 'status', 'files', 'registryDependencies', 'platforms']) {
    if (!(k in item)) fail(`registry item "${item.id ?? '?'}" is missing "${k}".`)
  }
  for (const ex of item.examples ?? []) if (!(ex in DEMOS)) fail(`registry item "${item.id}" names unknown example "${ex}".`)
}

const demos = {}
for (const [id, file] of Object.entries(DEMOS)) {
  const p = join(repo, file)
  if (!existsSync(p)) fail(`Demo "${id}" expects ${file}, which does not exist.`)
  demos[id] = { id, file, source: readFileSync(p, 'utf8').replace(/\r\n/g, '\n') }
}

// Component source files, for the manual-install fallback and the /r/*.json items.
const sources = {}
for (const item of registry.items) {
  for (const f of item.files) {
    const p = join(repo, f.source)
    if (!existsSync(p)) fail(`registry item "${item.id}" lists ${f.source}, which does not exist.`)
    sources[f.source] = readFileSync(p, 'utf8').replace(/\r\n/g, '\n')
  }
}

mkdirSync(out, { recursive: true })
writeFileSync(join(out, 'registry.json'), JSON.stringify(registry, null, 2))
writeFileSync(join(out, 'demos.json'), JSON.stringify(demos, null, 2))
writeFileSync(join(out, 'sources.json'), JSON.stringify(sources))
console.log(`[aero docs] generated: ${registry.items.length} registry items, ${Object.keys(demos).length} demos`)
