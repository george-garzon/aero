---
name: aero
description: Build Flutter screens with Aero: choose components, install them with the aero CLI, style with utility classes or AeroStyle, and keep motion and accessibility correct.
---

# Using Aero in a Flutter app

## Discover

- `aero list` (or `aero list --json`) shows registry items and which are installed.
- Installed source lives in `lib/aero/`; import `package:<app>/aero/aero.dart`.

## Install safely

1. `aero init` once (writes `aero.json`, installs `core`).
2. `aero add <id>...`; run with `--dry-run` first if unsure.
3. If it reports files *changed locally*, run `aero diff <id>` and ask the user before `--overwrite`.
4. Never edit `aero.json` hashes by hand.

## Choose components

| Need | Use |
| --- | --- |
| Main or secondary action | `AeroButton(label, onPressed:, variant:)` |
| Icon-only action | `AeroIconButton(icon:, semanticLabel:, onPressed:)` (label required) |
| Grouped content, tappable row | `AeroCard(child:, onPressed:)` |
| Switch between 2–5 views | `AeroTabs<T>(tabs:, value:, onChanged:)` |
| Focused task over the screen | `showAeroSheet(context:, builder:, detents:)` |
| Trend over time, parts of a total | `AeroAreaChart<T>(data:, x:, series: [AeroChartSeries(label:, value:)], stack:)` |
| Status label | `AeroBadge(label, variant:)` |
| Setting that applies at once | `AeroSwitch(value:, onChanged:, semanticLabel:)` |
| Choice confirmed later | `AeroCheckbox(value:, onChanged:, label:)` |
| Text entry, search | `AeroInput(label:, error:, keyboardType:)`, `AeroInput.search(onChanged:)` |
| Loading placeholder | `AeroSkeleton(width:, height:)`, `AeroSkeletonText(lines:)` (label the region) |
| Confirm before acting | `await showAeroDialog<T>(context:, title:, actions: [AeroDialogAction(label, value:)])` |
| Brief feedback, Undo | `showAeroToast(context, message, actionLabel:, onAction:)` |
| Top-level destinations | `AeroNavBar<T>(items: [AeroNavItem(...)], value:, onChanged:)`; pad content by `AeroNavBar.heightOf(context)` |
| Frosted surface over photos/maps | `AeroGlass(...)`, `className: 'glass rounded-full'`, or `variant: ...glass`; `AeroGlassGroup(merge: 24)` joins neighbours, `AeroGlassTouch` stretches under a finger. List `lib/aero/core/aero_glass.frag` under `flutter: shaders:`. Lower cost with `glassQuality` |
| Layout + styling | `AeroBox(className:, children:)`, `AeroText(text, className:)` |

## Style

- Class strings: `bg-surface rounded-2xl p-4 gap-2 row items-center text-muted font-semibold`.
- Variants: `dark: light: ios: android: web: sm: md: lg: pressed: hover: focus: disabled: selected:`.
- Spacing is a 4 px grid (`p-4` = 16). Arbitrary values: `p-[13]`, `rounded-[12]`, `bg-[#0EA5E9]`.
- Colors are roles: background, surface, elevated, foreground, muted, subtle, border, accent, on-accent, success, warning, destructive. Opacity: `bg-accent/10`.
- Prefer the typed `AeroStyle(...)` in reusable widgets; class strings in screens.
- Unknown classes are ignored and reported in debug output with a suggestion. Fix them.

## Motion and accessibility

- `.pressable(onPressed:)` and `.animateIn(slide: 12)` on any widget; both respect reduced motion.
- Haptics are opt-in (`haptic: AeroHaptic.selection`).
- Give every icon-only control a `semanticLabel`; keep text in Aero text styles so text scaling works; let rows wrap or flex rather than fixing widths.
