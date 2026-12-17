# Aero: working on this repo

Mobile-first Flutter UI toolkit + CLI + docs site. MIT. Agents that only *use* Aero in an
app: read `skills/aero/SKILL.md`.

## Layout

| Path | What |
| --- | --- |
| `packages/aero_kit/lib/src/core/` | tokens, theme + presets, style engine, motion, primitives, `AeroApp`. Registry item `core`. |
| `packages/aero_kit/lib/src/components/` | one file per component. Each is a registry item. |
| `registry/registry.json` | maps source files to install targets; schema in `registry.schema.json`. |
| `packages/aero_cli/` | the `aero` command (args, path, crypto only). |
| `apps/showcase/lib/demos/` | one demo per file, **shown verbatim in the docs**: write them as copy-ready user code. Ids live in `demos.dart` and are a contract with the docs and registry `examples`. |
| `apps/docs/` | React docs site; reads demo files and the registry at build time. |

## Rules

- Files in the registry import only `dart:`, `package:flutter/` and each other **by relative path**. A test in `aero_cli` enforces it. No third-party runtime dependencies in `aero_kit` (ADR 0001).
- A new component = file in `components/` + export in `aero_kit.dart` + registry entry + demo + tests + docs page. Label it `experimental` until its API is reviewed.
- Styles: component defaults < `className` < `style:`. Use semantic color roles, never raw colors, in components.
- Every interactive component: `AeroPressable` or equivalent semantics, keyboard activation, visible focus, a hit area ≥ `theme.minTouchTarget`, reduced-motion behaviour, and tests for each.
- Motion must be interruptible (`controller.springTo(...)` keeps velocity) and checked under reduced motion.
- Don't claim what isn't built: docs and README mark planned work as planned.

## Verify before finishing

```bash
flutter pub get                                   # repo root
(cd packages/aero_kit && flutter analyze && flutter test)
(cd apps/showcase && flutter analyze && flutter test)
(cd packages/aero_cli && dart analyze && dart test)
bash tooling/e2e_cli.sh                            # after changing registry files
(cd apps/docs && pnpm install && pnpm typecheck && pnpm build)
```

Showcase tests render every demo at 390 × 844 in light, dark, and native preset at 1.5× text; a new demo must pass them.
