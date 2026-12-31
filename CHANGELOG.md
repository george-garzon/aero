# Changelog

## Unreleased: 0.1.0-dev.1

First vertical slice. Experimental; nothing published.

- Tokens, Minimal and Native presets, animated `AeroTheme`, `AeroApp`.
- Style engine: typed `AeroStyle`, utility class parser with variants and diagnostics.
- `AeroBox`, `AeroText`, `AeroSpinner`; `AeroPressable`, `AeroAnimateIn`, `AeroAnimatedNumber`.
- Components: Button, IconButton, Card, Tabs, Bottom Sheet.
- Components: Badge, Switch, Checkbox, Input (with `AeroInput.search`), Skeleton, Dialog, Toast, Navigation bar.
- Glass: `AeroGlass`, `AeroGlassGroup`, `glass` / `glass-thin` / `glass-thick` utilities, glass variants on Button, Card, Badge and Input, and `AeroThemeData.glassQuality` (`full`, `reduced`, `solid`; solid under high contrast). Built from `BackdropFilter`.
- More glass: `AeroTabs(glass: true)` (glass track; the thumb becomes a lens while dragged), `showAeroSheet(glass: true)` (thick glass over a lighter scrim), and a glass cap on `AeroCheckbox` while pressed.
- `AeroPressable` gains `toggled` and `checked` semantics; `h-px` / `w-px` hairline sizes.
- Docs: prerender no longer corrupts code samples containing `$&` or `$'`; live previews work under `pnpm dev`.
- Area Chart: natural, linear and step curves, stacked and expanded stacks, gradient fills, axes, a scrubbable tooltip and a legend; morphs on data changes. Ten examples in the showcase and docs.
- Chart palette color roles `chart1`–`chart5` (`bg-chart-1`…), with defaults, in every preset.
- Logbook preset, for trackers and journals, and `AeroThemeData.shadowScale`.
- Components: Icon Tile, Section Header, Activity Grid, Week Strip, Day Dots, Entry Table, Session Bar, Toolbar.
- Navigation bar: a detached `trailingAction` and a neutral tone. Stat: units, goals, larger numerals and `AeroStatRow`. Charts: reference lines, series that end early, trailing axis, bars colored by value.
- Showcase: a Logbook tracker app.
- Type scale: sized and tracked like text in iOS apps (body 15, secondary 13.5), in every preset. `AeroPreset.withFont` sets a font family. List headers are sentence case; the navigation bar is 60 high.
- Registry: `nav-bar` now lists its `badge` dependency.
- Liquid glass: glass is now modelled on iOS. `AeroGlassQuality.liquid`, the new default, folds the backdrop at the rim with Aero's own shader on Impeller and on Flutter web; elsewhere it draws as `full`. New face tones hold lightness to a range that keeps text readable, and blur is lighter than before.
- `AeroGlassGroup(merge:)` joins neighbouring surfaces, `AeroGlassTouch` stretches and lights glass under a finger (built into glass buttons), and `glass-clear` is crystal. The floating navigation bar can be dragged with a lens; Tabs, Switch and Slider lenses are clear glass.
- Checkbox: a held box rises under a clear lens instead of a painted sheen. Glass bars and sheets no longer draw a rim along the edge of the screen.
- The default accent is blue, `#287BFF` (`AeroThemeData.aeroBlue`). White on it is 3.9:1, enough for large text and controls but under 4.5:1 for small text; set `accent` to `#1468EF` if you need that.
- `AeroSoftEdge`: a blur that ramps up toward one side with no line. The top bar and the scroll edge's blur use it; the top bar's buttons are round glass.
- Dialogs, action sheets and glass bottom sheets are rounder and lighter, and glass sheets float off the screen's edges. Stacked toasts are blank slivers of the front toast's size and slide in from the edge.
- Page dots on glass: idle dots are a faint foreground, so they show over photos.
- An Aero app icon for the showcase (iOS, Android, web), also used as the docs favicon and logo. `apps/docs/scripts/render-icons.mjs` draws every size.
- Showcase: public-domain photos behind the glass demos instead of painted backgrounds.
- Docs: a Glass section with a picture or a clip from the app renderer on every component that draws on glass, a gallery on the Glass page, and eight new glass demos.
- Registry and CLI: `.frag` files. `aero add` and `aero doctor` say which shaders to list in pubspec.yaml.
- `aero` CLI: init, add, list, diff, doctor.
- Showcase app with travel dashboard; docs site.
