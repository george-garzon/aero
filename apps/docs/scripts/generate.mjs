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
  'switch-glass': 'apps/showcase/lib/demos/switch_glass.dart',
  'checkbox-glass': 'apps/showcase/lib/demos/checkbox_glass.dart',
  'slider-glass': 'apps/showcase/lib/demos/slider_glass.dart',
  'chips-glass': 'apps/showcase/lib/demos/chips_glass.dart',
  'stepper-glass': 'apps/showcase/lib/demos/stepper_glass.dart',
  'toggle-group-glass': 'apps/showcase/lib/demos/toggle_group_glass.dart',
  'select-glass': 'apps/showcase/lib/demos/select_glass.dart',
  'stat-glass': 'apps/showcase/lib/demos/stat_glass.dart',
  'glass-split': 'apps/showcase/lib/demos/glass_split.dart',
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
  'slider-filters': 'apps/showcase/lib/demos/slider_filters.dart',
  'radio-group-fares': 'apps/showcase/lib/demos/radio_group_fares.dart',
  'stepper-passengers': 'apps/showcase/lib/demos/stepper_passengers.dart',
  'toggle-group-views': 'apps/showcase/lib/demos/toggle_group_views.dart',
  'select-country': 'apps/showcase/lib/demos/select_country.dart',
  'otp-field-verify': 'apps/showcase/lib/demos/otp_field_verify.dart',
  'chips-filters': 'apps/showcase/lib/demos/chips_filters.dart',
  'rating-review': 'apps/showcase/lib/demos/rating_review.dart',
  'popover-fare': 'apps/showcase/lib/demos/popover_fare.dart',
  'menu-actions': 'apps/showcase/lib/demos/menu_actions.dart',
  'tooltip-toolbar': 'apps/showcase/lib/demos/tooltip_toolbar.dart',
  'context-menu-preview': 'apps/showcase/lib/demos/context_menu_preview.dart',
  'action-sheet-share': 'apps/showcase/lib/demos/action_sheet_share.dart',
  'alert-variants': 'apps/showcase/lib/demos/alert_variants.dart',
  'progress-variants': 'apps/showcase/lib/demos/progress_variants.dart',
  'empty-state-trips': 'apps/showcase/lib/demos/empty_state_trips.dart',
  'list-settings': 'apps/showcase/lib/demos/list_settings.dart',
  'swipe-actions-inbox': 'apps/showcase/lib/demos/swipe_actions_inbox.dart',
  'accordion-faq': 'apps/showcase/lib/demos/accordion_faq.dart',
  'accordion-expandable-card': 'apps/showcase/lib/demos/accordion_expandable_card.dart',
  'separator-basic': 'apps/showcase/lib/demos/separator_basic.dart',
  'top-bar-large': 'apps/showcase/lib/demos/top_bar_large.dart',
  'scaffold-tabs': 'apps/showcase/lib/demos/scaffold_tabs.dart',
  'carousel-featured': 'apps/showcase/lib/demos/carousel_featured.dart',
  'refresh-inbox': 'apps/showcase/lib/demos/refresh_inbox.dart',
  'scroll-edge-lists': 'apps/showcase/lib/demos/scroll_edge_lists.dart',
  'bar-chart-interactive': 'apps/showcase/lib/demos/bar_chart_interactive.dart',
  'bar-chart-horizontal': 'apps/showcase/lib/demos/bar_chart_horizontal.dart',
  'line-chart-multiple': 'apps/showcase/lib/demos/line_chart_multiple.dart',
  'pie-chart-donut': 'apps/showcase/lib/demos/pie_chart_donut.dart',
  'pie-chart-basic': 'apps/showcase/lib/demos/pie_chart_basic.dart',
  'avatar-people': 'apps/showcase/lib/demos/avatar_people.dart',
  'stat-tiles': 'apps/showcase/lib/demos/stat_tiles.dart',
  'sparkline-trends': 'apps/showcase/lib/demos/sparkline_trends.dart',
  'timeline-flight': 'apps/showcase/lib/demos/timeline_flight.dart',
  'button-group': 'apps/showcase/lib/demos/button_group.dart',
  'card-selectable': 'apps/showcase/lib/demos/card_selectable.dart',
  'input-notes': 'apps/showcase/lib/demos/input_notes.dart',
  'switch-variants': 'apps/showcase/lib/demos/switch_variants.dart',
  'nav-bar-actions': 'apps/showcase/lib/demos/nav_bar_actions.dart',
  'tabs-underline': 'apps/showcase/lib/demos/tabs_underline.dart',
  'bottom-sheet-controller': 'apps/showcase/lib/demos/bottom_sheet_controller.dart',
  'dialog-async': 'apps/showcase/lib/demos/dialog_async.dart',
  'dialog-full-screen': 'apps/showcase/lib/demos/dialog_full_screen.dart',
  'toast-loading': 'apps/showcase/lib/demos/toast_loading.dart',
  'icon-tile-hues': 'apps/showcase/lib/demos/icon_tile_hues.dart',
  'section-header-variants': 'apps/showcase/lib/demos/section_header_variants.dart',
  'activity-grid-habit': 'apps/showcase/lib/demos/activity_grid_habit.dart',
  'week-strip-journal': 'apps/showcase/lib/demos/week_strip_journal.dart',
  'day-dots-streak': 'apps/showcase/lib/demos/day_dots_streak.dart',
  'entry-table-sets': 'apps/showcase/lib/demos/entry_table_sets.dart',
  'session-bar-timer': 'apps/showcase/lib/demos/session_bar_timer.dart',
  'toolbar-session': 'apps/showcase/lib/demos/toolbar_session.dart',
  'nav-bar-detached': 'apps/showcase/lib/demos/nav_bar_detached.dart',
  'stat-goal': 'apps/showcase/lib/demos/stat_goal.dart',
  'area-chart-pace': 'apps/showcase/lib/demos/area_chart_pace.dart',
  'bar-chart-goal': 'apps/showcase/lib/demos/bar_chart_goal.dart',
  logbook: 'apps/showcase/lib/screens/logbook/logbook_app.dart',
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

// Demos marked `fullBleed` are whole screens; the site previews those in a phone.
const demoList = readFileSync(join(repo, 'apps/showcase/lib/demos/demos.dart'), 'utf8')
const screens = new Set(demoList.split(/^  Demo\('/m).slice(1).filter((d) => d.includes('fullBleed: true')).map((d) => d.slice(0, d.indexOf("'"))))

const demos = {}
for (const [id, file] of Object.entries(DEMOS)) {
  const p = join(repo, file)
  if (!existsSync(p)) fail(`Demo "${id}" expects ${file}, which does not exist.`)
  demos[id] = { id, file, phone: screens.has(id), source: readFileSync(p, 'utf8').replace(/\r\n/g, '\n') }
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
