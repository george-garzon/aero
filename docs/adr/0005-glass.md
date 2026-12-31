# 0005: Glass material

Status: accepted (experimental). The look and the renderer were changed by the
update at the end.

## Context

We want a frosted-glass look for bars, floating controls and overlays. The
visual reference is the Liquid Glass UI React library (bilalgursen/liquid-glass,
MIT). That library draws glass with its own WebGL2 renderer and refraction
constants. We copy no code or constants from it, and we do not port its engine.

Constraints: no third-party runtime dependencies (ADR 0001), registry files are
plain Dart copied into apps (ADR 0003), and the result must hold up on mid-range
phones.

## Decision

- `AeroGlass` uses `BackdropFilter`. At `full` quality it composes a Gaussian
  blur with a saturation boost of 1.6, then adds a surface-color tint, a top
  sheen and a hairline rim lit from the top left. It also draws a shadow that is
  clipped to stay outside the shape, so the shadow never darkens the glass.
- There are three materials (`thin`, `regular`, `thick`) with fixed blur sigmas
  and tints. The tints were raised after a 390 px check showed muted text losing
  contrast over dark backdrops.
- `AeroThemeData.glassQuality` is one of `full`, `reduced` or `solid`. Glass
  switches to `solid` by itself when `MediaQuery.highContrast` is on. The filter
  widget stays in the tree with `enabled: false`, so changing quality never
  rebuilds child state.
- `AeroGlassGroup` wraps `BackdropGroup`, so surfaces that do not overlap can
  share one backdrop capture. It is opt-in, not global: a global group would make
  later overlays, such as a dialog over a page, blur a stale backdrop.
- Filters are cached per (material, quality).
- Components use glass where it pays: the nav bar, toasts, the dialog, and glass
  variants of Button, Card, Badge and Input. The Switch knob becomes glass only
  while it is held.
- The style engine gets `glass`, `glass-thin` and `glass-thick` utilities, and an
  `AeroStyle.glass` field. In a glass box, `bg-*` tints the glass.

## Not done

- Refraction or lensing. `ImageFilter.shader` needs a compiled shader asset
  declared in the app's pubspec, and the copy-in registry cannot install that
  today. It is also Impeller-only.
- Device measurements. There are no frame-time numbers yet. The roadmap tracks
  profiling on physical devices.

## Naming

We call it "glass" or "Aero glass". Docs say plainly that it is not Apple's
Liquid Glass and does not refract light.

## Update, 2026-12-30: liquid glass

We now want glass to look and behave very close to iOS. The reference is
[liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets) (MIT),
built on [liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer).

### Options

- **Depend on either package.** ADR 0001 rules it out: every app that runs
  `aero add` would inherit the dependency. liquid_glass_renderer 1.0 is also a
  pre-release that needs Flutter 3.47.
- **Copy their code.** The licences allow it, but the engine is thousands of
  lines and is built around a widget set of its own.
- **Write our own, and credit them.** Chosen.

### Decision

- `aero_glass.frag` is one shader of about 150 lines: a signed distance for up
  to eight rounded rectangles, a fold at the rim, a face tone, and the edge
  light. The fold depth, face tones and rim follow the values that
  liquid_glass_widgets measured from iOS. Side-by-side renders were used to tune it.
- `AeroGlassQuality.liquid` is the default. It needs `ImageFilter.shader`, so
  Impeller, or Flutter web (below). Everywhere else, and when the shader is not listed in pubspec.yaml,
  it draws as `full`, which has the same tone and rim without the fold.
- The dark face is held darker than the reference on small controls, so white
  text keeps about 4.5:1 over a white page.
- The lens finds its position each time the scene is composited, because a
  scroll can move a surface without repainting it. The cost is that a scene with
  glass in it is never retained whole.
- The registry accepts `.frag` files. The CLI does not edit pubspec.yaml; it
  prints the lines to add, and `aero doctor` checks them.

- Flutter web has no shader backdrop filter. There the lens composes the layers
  painted before it into an image and runs the same shader over that.
- `AeroSoftEdge` uses the same shader with a ramp in place of a shape, because
  stacked blurs with different heights show a line where each one starts.

### Known gaps

- On Flutter web each lens redraws the layers behind it into an image on every
  paint. This held 60 fps on one Mac in Chrome; it has not been measured on phones.
- Not measured on physical devices.
- Merged surfaces share one material and cannot be rotated on their own.
