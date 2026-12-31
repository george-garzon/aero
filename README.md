# Aero

![Aero, the mobile-first UI toolkit for Flutter: three phones showing a training log app built with it](docs/readme-hero.webp)

**Flutter, refined.** An open-source, mobile-first UI toolkit for Flutter: semantic
tokens, utility styling, fluid spring motion, and components you install as source
you own.

> **Status: 0.1.0-dev, experimental.** Nothing is published to pub.dev yet. The APIs
> below work from this repository and will change before a release.

```dart
AeroBox(
  className: 'bg-surface rounded-2xl p-4 gap-2 dark:bg-elevated ios:rounded-3xl',
  children: [
    AeroText('Total distance', className: 'text-sm text-muted'),
    AeroText('12,482 mi', className: 'text-3xl font-bold tabular-nums'),
  ],
)
```

## What's here

| | Status |
| --- | --- |
| Tokens, Minimal, Native (iOS/Android) + Logbook presets, animated `AeroTheme`, `AeroApp` | experimental |
| Style engine: typed `AeroStyle` + class strings with `dark: ios: android: sm: md: lg: pressed: hover: focus: disabled:` | experimental |
| Motion: spring press feedback, `.pressable()`, `.animateIn()`, `AeroAnimatedNumber`, opt-in haptics, reduced motion | experimental |
| Components: Button / IconButton, Card, Tabs (segmented control), Bottom Sheet, Area Chart, Badge, Switch, Checkbox, Input / Search, Skeleton, Dialog, Toast, Navigation bar | experimental |
| Glass material (`AeroGlass`, `glass` utilities, glass variants): an iOS-style material with a refracting rim, merging surfaces and touch response, drawn by Aero's own shader on Impeller and Flutter web; plain blur on other renderers. Not Apple's Liquid Glass | experimental |
| `aero` CLI: `init`, `add`, `list`, `diff`, `doctor` (local registry) | experimental |
| Showcase app + travel dashboard screen | shipped (demo) |
| Docs site (`apps/docs`) | in progress |
| More components, presets, screens, MCP server, native bridges | planned, see [docs/ROADMAP.md](docs/ROADMAP.md) |

## Repository

```text
packages/aero_kit   the toolkit (Flutter SDK only, no third-party runtime deps)
packages/aero_cli   the `aero` command
registry/           registry.json: what `aero add` installs, and from where
apps/showcase       Flutter showcase (iOS, Android, web) and the docs' live previews
apps/docs           documentation website (React)
docs/               ADRs and the roadmap
tooling/            end-to-end scripts
```

## Prerequisites

Flutter 3.44 or newer (developed on 3.44.9 / Dart 3.12.2). For the docs site: Node 22 and pnpm 10.

## Run it

```bash
flutter pub get                       # once, at the repo root (Dart workspace)
cd apps/showcase && flutter run       # pick a device; add -d chrome for the web
```

## Use it in your app

**As source you own (recommended):**

```bash
# From this checkout, until the CLI is published:
dart pub global activate --source path packages/aero_cli

cd your_flutter_app
aero init                 # aero.json + lib/aero/core
aero add button tabs      # copies components and their dependencies
aero list                 # what's available, what's installed
aero diff button          # your copy vs the registry
aero doctor               # checks the setup
```

Then `import 'package:your_app/aero/aero.dart';`. Every file is yours to edit; `aero add`
never overwrites a changed file without `--overwrite`.

**As a package:** add `aero_kit` as a path or git dependency
(`git: {url: https://github.com/george-garzon/aero, path: packages/aero_kit}`) and
`import 'package:aero_kit/aero_kit.dart';`.

## Verify

```bash
cd packages/aero_kit && flutter analyze && flutter test
cd apps/showcase      && flutter analyze && flutter test
cd packages/aero_cli  && dart analyze && dart test
bash tooling/e2e_cli.sh   # fresh app + aero init/add + analyze + widget test
```

## Known limitations

- Verified locally on Windows (unit/widget tests, web build). The CI workflow is written but has not run yet. No iOS/Android device or profile-mode measurements yet, so no performance claims are made.
- Native preset is a Flutter approximation of platform styling, not native rendering.
- Bottom sheet: dragging up from inside scrolled content scrolls the content instead of expanding the sheet.
- No golden tests yet.

## License

MIT for original Aero code; see [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
