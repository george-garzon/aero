# ADR 0003: Source-owned distribution through a local registry

- Status: accepted · 2026-12-15

## Decision

- The single source of truth for a component is its file in `packages/aero_kit/lib/src`.
  `registry/registry.json` maps those files to install targets under the app's
  `lib/aero/`. Registry files import only `dart:`, `package:flutter/` and each other
  by relative path (enforced by a test), so copies need no import rewriting.
- `aero init` writes `aero.json` and installs `core`; `aero add` resolves
  `registryDependencies` transitively (cycle-checked) and installs dependencies first.
- `aero.json` records a SHA-256 per written file. A file whose content differs from
  the registry is classified as *update* (untouched locally), *modified* (edited locally)
  or *untracked* (not written by aero). Any of these aborts the whole install before
  anything is written, unless `--overwrite` is given. `aero diff` shows the difference.
- Writes are confined to the project root: manifest paths must be relative,
  forward-slash, without `..`; the configured directory must be under `lib/`; the
  nearest existing parent is resolved through symlinks before writing.
- Pub dependencies an item declares are reported with the exact `flutter pub add`
  command; the CLI does not run it.
- Only local registries are supported. Remote registries are refused with a message
  until there is a signed/pinned distribution story; the CLI never executes fetched code.
