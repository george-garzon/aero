# 0005: Glass material

Status: accepted (experimental)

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
