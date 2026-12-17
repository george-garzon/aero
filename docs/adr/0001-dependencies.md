# ADR 0001: No third-party runtime dependencies in the toolkit

- Status: accepted · 2026-12-15
- Context: Phase A, Flutter 3.44.9 / Dart 3.12.2

## Decision

`aero_kit` depends only on the Flutter SDK. Styling, springs, press feedback and the
modal sheet are written in Aero. The in-place map sheet in the showcase uses Flutter's
own `DraggableScrollableSheet`.

## Why

Aero components are distributed as source (`aero add` copies them into the app).
Every package a component imports becomes the app's dependency, version constraints
included. Keeping the copied files SDK-only keeps them editable and conflict-free.

## What we evaluated (pub.dev, 2026-12-15)

| Package | Version | License | Assessment |
| --- | --- | --- | --- |
| mix | 2.5.0 (needs Flutter ≥ 3.44) | BSD-3-Clause | Mature typed styling engine with variants. Adopting it would make every copied component depend on Mix's spec model; Aero's string utilities would be a layer over a layer. Revisit as an optional adapter. |
| naked_ui | 1.5.0 | BSD-3-Clause | Headless behaviours. Small adoption (11 likes at review time); Aero needs only press/focus/keyboard for this slice, which `FocusableActionDetector` covers. |
| remix | 0.2.0 | BSD-3-Clause | Built on Mix + Naked UI; pre-1.0. |
| flutter_animate | 4.5.2 (last release 2024-11) | BSD-3-Clause | Good extension API, overlaps with `.animateIn()`, pulls in `flutter_shaders`. Not needed for the motion in scope. |
| motor | 2.0.0 | MIT | Spring/motion library. `SpringSimulation` from the SDK covers our interruptible springs. |
| smooth_sheets | 1.4.0 | MIT | Excellent sheets (scroll handoff, navigation). Brings `material_ui` and `navigator_resizable`. Strong candidate for an optional `aero_sheets` adapter later. |

## Consequences

- We own spring tuning, sheet gestures and the style parser, and test them (see `packages/aero_kit/test`).
- Known gap vs smooth_sheets: dragging a sheet *up* from inside scrolled content scrolls the content instead of expanding the sheet (pulling down at the top does move the sheet).
- Names: `aero_ui` is taken on pub.dev by an unrelated package, so the runtime is `aero_kit` and the CLI `aero_cli` (both free at review time). Nothing is published.
