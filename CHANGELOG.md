# Changelog

## Unreleased: 0.1.0-dev.1

First vertical slice. Experimental; nothing published.

- Tokens, Minimal and Native presets, animated `AeroTheme`, `AeroApp`.
- Style engine: typed `AeroStyle`, utility class parser with variants and diagnostics.
- `AeroBox`, `AeroText`, `AeroSpinner`; `AeroPressable`, `AeroAnimateIn`, `AeroAnimatedNumber`.
- Components: Button, IconButton, Card, Tabs, Bottom Sheet.
- Components: Badge, Switch, Checkbox, Input (with `AeroInput.search`), Skeleton, Dialog, Toast, Navigation bar.
- Glass: `AeroGlass`, `AeroGlassGroup`, `glass` / `glass-thin` / `glass-thick` utilities, glass variants on Button, Card, Badge and Input, and `AeroThemeData.glassQuality` (`full`, `reduced`, `solid`; solid under high contrast). Built from `BackdropFilter`; no refraction.
- More glass: `AeroTabs(glass: true)` (glass track; the thumb becomes a lens while dragged), `showAeroSheet(glass: true)` (thick glass over a lighter scrim), and a glass cap on `AeroCheckbox` while pressed.
- `AeroPressable` gains `toggled` and `checked` semantics; `h-px` / `w-px` hairline sizes.
- Docs: prerender no longer corrupts code samples containing `$&` or `$'`; live previews work under `pnpm dev`.
- Area Chart: natural, linear and step curves, stacked and expanded stacks, gradient fills, axes, a scrubbable tooltip and a legend; morphs on data changes. Ten examples in the showcase and docs.
- Chart palette color roles `chart1`–`chart5` (`bg-chart-1`…), with defaults, in every preset.
- An Aero app icon for the showcase (iOS, Android, web), also used as the docs favicon and logo. `apps/docs/scripts/render-icons.mjs` draws every size.
- `aero` CLI: init, add, list, diff, doctor.
- Showcase app with travel dashboard; docs site.
