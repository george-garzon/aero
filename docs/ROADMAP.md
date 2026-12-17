# Roadmap

Status legend: **shipped** (in this repo, tested) · **experimental** (shipped, API may change) · **planned** · **not available**.

## Phase A: working vertical slice

- [x] Inspect toolchain and reference docs; ADRs 0001–0004
- [x] Dart pub workspace: `packages/aero_kit`, `packages/aero_cli`, `apps/showcase`
- [x] Semantic tokens; Minimal and Native presets (iOS and Android flavours); animated theme scope; `AeroApp`
- [x] Style engine: typed `AeroStyle`, class-string parser, variants, diagnostics, cache
- [x] `AeroBox`, `AeroText`, `AeroSpinner`
- [x] Motion: `AeroPressable`, `AeroAnimateIn`, `AeroAnimatedNumber`, `.pressable()`, `.animateIn()`, opt-in haptics, reduced motion
- [x] Components (experimental): Button / IconButton, Card, Tabs (segmented control), Bottom Sheet
- [x] Showcase app with theme / preset / platform switches, style playground, embed mode
- [x] Travel dashboard screen (mock map, draggable sheet, countdown, itinerary, fare chart, seat sheet)
- [x] Registry manifest + JSON schema; CLI `init`, `add`, `list`, `diff`, `doctor`
- [x] CLI end-to-end in a fresh Flutter app (`tooling/e2e_cli.sh`)
- [ ] Docs site (`apps/docs`), built in parallel; see its README for status
- [x] CI workflow for analysis and tests

## Phase B: public MVP (planned)

- [x] Badge, Input/Search, Switch, Checkbox, Navigation bar, Dialog, Toast, Skeleton (experimental)
- [x] Glass material: `AeroGlass`, utilities, variants, quality tiers, shared backdrops (experimental)
- [ ] Glass refraction / lensing with a fragment shader (needs shader-asset support in the registry)
- [ ] Glass: profile on physical iOS and Android devices and publish frame times
- [ ] Remaining component families: Collapsible header, Context menu/Popover, Expandable card, Stat tile, Map sheet pattern
- [ ] Presets: Travel, Fitness, Luxury
- [ ] Activity feed and productivity screens; installable screen templates (`aero add screen …`)
- [ ] Golden tests with bundled test fonts, run on one CI platform
- [ ] Sheet: expand from inside scrolled content (scroll handoff upward)
- [ ] Profile-mode measurements on physical iOS and Android devices
- [ ] Remote registry with pinned versions; `aero add` dependency fetching (opt-in)
- [ ] Publish `aero_kit` / `aero_cli` (after API review and name check)

## Phase C: advanced (planned)

- [ ] Optional native bridges (menus, pickers) behind explicit platform APIs
- [ ] Read-only MCP server: `search_components`, `get_component`, `get_examples`, `get_design_tokens`, `get_platform_support`
- [ ] Analyzer rules (`aero_lint`) for unknown utilities at edit time
- [ ] Compile-time style generation, only if profiling shows parse cost matters
