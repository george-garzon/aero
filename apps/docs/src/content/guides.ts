import type { Page } from './types'

export const REPO_URL = 'https://github.com/george-garzon/aero'

const ACTIVATE = `# From a checkout of the Aero repository (nothing is published yet)
dart pub global activate --source path packages/aero_cli`

export const START: Page[] = [
  {
    path: '/docs',
    group: 'start',
    title: 'Introduction',
    description: 'Aero is an open-source, mobile-first UI toolkit for Flutter: semantic tokens, utility styling, spring motion and components whose source you own.',
    blocks: [
      { type: 'p', text: 'Aero gives a Flutter app the parts that make an interface feel considered: a token system that knows about light, dark and the platform it runs on, a styling API that reads like utility classes but resolves to typed Dart, motion that springs and can be interrupted, and a handful of components built with accessibility from the first line.' },
      { type: 'p', text: 'It is not a Material skin. Components draw their own visuals from Aero tokens, and they work inside an existing `MaterialApp` or `CupertinoApp` as well as in `AeroApp`.' },
      { type: 'h', text: 'Two ways to use it' },
      { type: 'list', items: [
        '**Own the source.** The `aero` CLI copies a component into `lib/aero/` in your app. It is your code from then on: edit it, rename it, delete what you do not need. `aero diff` shows how your copy differs from the registry.',
        '**Depend on the package.** Add `aero_kit` as a path or git dependency and import `package:aero_kit/aero_kit.dart`. The API is the same.',
      ] },
      { type: 'note', tone: 'warn', text: 'Aero is in early preview (`0.1.0-dev.1`). Nothing is published to pub.dev yet, and the API may change before 1.0. Everything marked available on this site is implemented and tested; everything else is labelled planned.' },
      { type: 'h', text: 'Components' },
      { type: 'components' },
      { type: 'h', text: 'Planned' },
      { type: 'p', text: 'Badge, input and search field, switch, checkbox, navigation bar, collapsible header, dialog, context menu, toast, expandable card, skeleton, stat tile, a chart adapter and a map sheet pattern are planned, as are the activity-feed and productivity screens, the Travel, Fitness and Luxury presets, an MCP server for agents, optional native bridges and a remote registry. None of them exist yet.' },
    ],
  },
  {
    path: '/docs/installation',
    group: 'start',
    title: 'Installation',
    description: 'Activate the CLI from a checkout and add components to a Flutter app, or depend on the package directly.',
    blocks: [
      { type: 'h', text: 'Requirements' },
      { type: 'list', items: ['Flutter 3.44 or newer (Dart 3.12).', 'An existing Flutter app, or a new one from `flutter create`.', 'A local checkout of the Aero repository while nothing is published.'] },
      { type: 'h', text: 'With the CLI' },
      { type: 'p', text: 'The CLI is not on pub.dev yet. Activate it from your checkout:' },
      { type: 'code', lang: 'bash', title: 'terminal', code: ACTIVATE },
      { type: 'p', text: 'Then, in your Flutter app:' },
      { type: 'code', lang: 'bash', title: 'terminal', code: 'aero init          # writes aero.json and installs the core into lib/aero/\naero add button    # copies Button and anything it needs\naero list          # what the registry offers, and what is installed' },
      { type: 'p', text: 'Import what you installed through the barrel the CLI keeps up to date:' },
      { type: 'code', lang: 'dart', title: 'lib/main.dart', code: "import 'aero/aero.dart';" },
      { type: 'p', text: 'Aero’s [glass](/docs/glass) bends the page behind it with a shader. List it in `pubspec.yaml` so Flutter compiles it; without it, glass is a plain blur:' },
      { type: 'code', lang: 'yaml', title: 'pubspec.yaml', code: `flutter:
  shaders:
    - lib/aero/core/aero_glass.frag` },
      { type: 'p', text: 'Every command takes `--dry-run`, which prints the plan and writes nothing. The CLI never overwrites a file you changed unless you pass `--overwrite`; see [CLI](/docs/cli).' },
      { type: 'h', text: 'As a package' },
      { type: 'p', text: 'Prefer a dependency to copied source? Point your `pubspec.yaml` at the repository:' },
      { type: 'code', lang: 'yaml', title: 'pubspec.yaml', code: `dependencies:
  aero_kit:
    git:
      url: ${REPO_URL}
      path: packages/aero_kit` },
      { type: 'code', lang: 'dart', title: 'lib/main.dart', code: "import 'package:aero_kit/aero_kit.dart';" },
      { type: 'note', text: 'The runtime package is `aero_kit`: the name `aero_ui` is already taken on pub.dev by an unrelated project.' },
      { type: 'h', text: 'Manual installation' },
      { type: 'p', text: 'Every file the CLI writes is listed in the [registry](/docs/registry) with its source path. Copy the core files into `lib/aero/core/` and a component into `lib/aero/components/`, keeping the relative imports between them. Aero has no third-party runtime dependencies, so there is nothing else to add.' },
    ],
  },
  {
    path: '/docs/quickstart',
    group: 'start',
    title: 'Quickstart',
    description: 'Wrap your app in a theme, compose a screen from utilities, and add a button with spring feedback.',
    blocks: [
      { type: 'h', text: '1. Add a theme' },
      { type: 'p', text: '`AeroApp` is a `MaterialApp` underneath with an Aero preset wired in. Use it for a new app:' },
      { type: 'code', lang: 'dart', title: 'lib/main.dart', code: `void main() => runApp(
      AeroApp(
        preset: AeroPreset.minimal(accent: const Color(0xFF287BFF)),
        themeMode: AeroThemeMode.system,
        home: const Dashboard(),
      ),
    );` },
      { type: 'p', text: 'Already have a `MaterialApp` or `CupertinoApp`? Keep it and wrap the part of the tree that uses Aero:' },
      { type: 'code', lang: 'dart', code: `AeroTheme.preset(
  preset: AeroPreset.native(),
  child: const Dashboard(),
)` },
      { type: 'h', text: '2. Compose with utilities' },
      { type: 'p', text: '`AeroBox` is a styled flex container; `AeroText` inherits from it. Class strings resolve to the same typed style you could write by hand.' },
      { type: 'code', lang: 'dart', code: `AeroBox(
  className: 'bg-surface rounded-2xl p-4 gap-2 shadow dark:bg-elevated',
  children: [
    AeroText('Total distance', className: 'text-sm text-muted'),
    AeroText('12,482 mi', className: 'text-3xl font-bold tabular-nums'),
  ],
)` },
      { type: 'h', text: '3. Add a component' },
      { type: 'code', lang: 'dart', code: `AeroButton('Book flight', onPressed: book)` },
      { type: 'p', text: 'It springs while held, shows a focus ring for keyboard users, activates on Enter and Space, reports itself to screen readers as a button, and never has a hit area under 44 points (48 on Android).' },
      { type: 'h', text: '4. Add motion' },
      { type: 'code', lang: 'dart', code: `TripCard(trip)
    .pressable(onPressed: () => open(trip))
    .animateIn(slide: 12)` },
      { type: 'p', text: 'Both helpers respect the system reduced-motion setting. Next: [Styling](/docs/styling) for the full grammar, [Themes](/docs/themes) for presets.' },
    ],
  },
]

export const GUIDES: Page[] = [
  {
    path: '/docs/styling',
    group: 'guides',
    title: 'Styling',
    description: 'Utility class strings and a typed style API that resolve to the same thing, with variants for dark mode, platforms, breakpoints and interaction states.',
    hero: 'style-utilities',
    registry: 'core',
    source: 'packages/aero_kit/lib/src/core/style.dart',
    blocks: [
      { type: 'p', text: 'Every Aero widget that takes `className` also takes `style`, an `AeroStyle`. The string is parsed once into an `AeroStyle` and cached; nothing in the string form is unavailable in the typed form, so you can avoid strings entirely.' },
      { type: 'h', text: 'Grammar' },
      { type: 'code', lang: 'text', code: 'class    := variant* utility\nvariant  := dark: | light: | ios: | android: | web: | sm: | md: | lg:\n          | pressed: | hover: | focus: | disabled: | selected:\nutility  := see the tables below' },
      { type: 'p', text: 'Classes are separated by whitespace. Variants stack: `dark:pressed:bg-subtle` applies only when both hold.' },
      { type: 'h', text: 'Spacing and size' },
      { type: 'table', head: ['Utility', 'Meaning'], rows: [
        ['`p-4` `px-4` `py-2` `pt-2` `pb-2` `ps-2` `pe-2`', 'Padding on the 4 px grid: `p-4` is 16. `pl`/`pr` are aliases of `ps`/`pe` and follow the text direction.'],
        ['`m-4` `mx-*` `my-*` `mt-*` …', 'Margin, same scale.'],
        ['`gap-2`', 'Space between children.'],
        ['`p-[13]` `h-px`', 'Arbitrary logical pixels; `px` is one logical pixel, for hairlines.'],
        ['`w-10` `h-10` `size-10` `w-full`', 'Width and height; `full` fills the parent.'],
        ['`min-w-*` `min-h-*` `max-w-*` `max-h-*`', 'Constraints.'],
      ] },
      { type: 'h', text: 'Layout' },
      { type: 'table', head: ['Utility', 'Meaning'], rows: [
        ['`row` / `col` (`flex-row` / `flex-col`)', 'Direction of children. Columns are the default.'],
        ['`items-start|center|end|stretch|baseline`', 'Cross-axis alignment. The default is `start`, not CSS’s `stretch`.'],
        ['`justify-start|center|end|between|around|evenly`', 'Main-axis alignment. Anything but `start` makes the box take the room it is given.'],
        ['`center`', '`items-center justify-center`.'],
        ['`flex-1` … `flex-12`', 'Share the parent box’s remaining space (an `Expanded`).'],
        ['`overflow-hidden`', 'Clip children to the rounded shape.'],
      ] },
      { type: 'h', text: 'Color, border and depth' },
      { type: 'table', head: ['Utility', 'Meaning'], rows: [
        ['`bg-surface` `text-muted` `border-border`', 'Semantic roles: background, surface, elevated, foreground, muted, subtle, border, accent, on-accent, success, warning, destructive, on-destructive, scrim.'],
        ['`bg-accent/10`', 'A role at 10 % opacity.'],
        ['`bg-[#0EA5E9]` `bg-white` `bg-transparent`', 'Literal colors. Prefer roles: they follow the theme.'],
        ['`border` `border-2`', 'Border width (1 px by default).'],
        ['`rounded` `rounded-sm|md|lg|xl|2xl|3xl|full|none` `rounded-[12]`', 'Corner radius from the theme’s radii.'],
        ['`shadow-sm` `shadow` `shadow-lg` `shadow-none`', 'Elevation, tuned per brightness.'],
        ['`opacity-50`', 'Opacity, 0–100.'],
        ['`transition`', 'Animate background, border, radius and padding changes.'],
        ['`glass` `glass-thin` `glass-thick`', 'Render the box as [glass](/docs/glass). A `bg-*` color tints it; `shadow-none` drops its shadow.'],
      ] },
      { type: 'h', text: 'Typography' },
      { type: 'table', head: ['Utility', 'Meaning'], rows: [
        ['`text-xs` … `text-5xl`', 'The theme’s type scale.'],
        ['`font-regular|medium|semibold|bold|black` `font-display`', 'Weight, or the display family.'],
        ['`text-left|center|right`', 'Alignment (start, center, end).'],
        ['`tracking-tight` `leading-relaxed`', 'Letter spacing in ems; line height as a multiple.'],
        ['`tabular-nums` `uppercase` `italic` `truncate` `line-clamp-2`', 'Figures, case, style and line limits.'],
      ] },
      { type: 'h', text: 'Variants' },
      { type: 'table', head: ['Variant', 'Applies when'], rows: [
        ['`dark:` `light:`', 'The theme’s brightness.'],
        ['`ios:` `android:` `web:`', 'The theme’s platform (or running on the web).'],
        ['`sm:` `md:` `lg:`', 'The window is at least 600, 840 or 1200 logical pixels wide.'],
        ['`pressed:` `hover:` `focus:` `disabled:` `selected:`', 'The nearest `AeroPressable` is in that state.'],
      ] },
      { type: 'h', text: 'Precedence' },
      { type: 'list', ordered: true, items: [
        'Component defaults, then `className`, then `style`: later wins.',
        'Within one string, a later utility overrides an earlier one for the same property: `p-2 p-6` is `p-6`.',
        'Variant utilities apply after every unconditional one, in source order, so `dark:bg-elevated bg-surface` is still elevated in dark mode.',
        'Padding and margin merge per side: `p-4 pt-0` keeps 16 on three sides.',
      ] },
      { type: 'h', text: 'Invalid classes' },
      { type: 'p', text: 'An unknown utility or variant is skipped, never guessed at. In debug builds Aero reports it once as a non-fatal Flutter error with the closest valid name: `Aero: "bg-surfce": unknown utility. Did you mean "bg-surface"?` Replace `AeroStyle.onDiagnostic` to make it throw in tests.' },
      { type: 'h', text: 'What it is not' },
      { type: 'p', text: 'This is not Tailwind and Flutter is not a browser. There is no cascade, no inheritance beyond text and icon style, and layout follows Flutter’s constraints: a `w-full` box inside an unbounded row fails the same way a `SizedBox(width: double.infinity)` would. Only the utilities listed here exist.' },
      { type: 'h', text: 'Performance' },
      { type: 'p', text: 'Parsed strings are kept in an LRU cache of 512 entries (`AeroStyle.cacheSize`). A box only listens to the window size if one of its variants is a breakpoint, and only to interaction states if one is a state. A compile-time generator has not been built: measure first.' },
    ],
  },
  {
    path: '/docs/design-tokens',
    group: 'guides',
    title: 'Design tokens',
    description: 'Semantic colors, a type scale, radii, a spacing grid, elevations and motion: what every component reads instead of raw values.',
    registry: 'core',
    source: 'packages/aero_kit/lib/src/core/tokens.dart',
    blocks: [
      { type: 'h', text: 'Colors' },
      { type: 'p', text: 'Components never use raw colors. They ask the theme for a role, so a preset can change every surface at once and dark mode is not an afterthought.' },
      { type: 'table', head: ['Role', 'Used for'], rows: [
        ['`background`', 'The page behind everything.'],
        ['`surface`', 'Cards, sheets and grouped content.'],
        ['`elevated`', 'Above surface: the selected segment, sheets in dark mode.'],
        ['`foreground` / `muted`', 'Primary and secondary text. Muted keeps 4.5:1 on background and surface.'],
        ['`subtle`', 'Quiet fills: tracks, secondary buttons, pressed states.'],
        ['`border`', 'Hairlines and outlines.'],
        ['`accent` / `onAccent`', 'Primary actions and selection, and what is drawn on them.'],
        ['`success` `warning` `destructive` / `onDestructive`', 'Status.'],
        ['`scrim`', 'The dimming layer behind modal surfaces.'],
      ] },
      { type: 'p', text: 'The test suite checks every preset in both brightnesses: foreground holds 7:1, muted text and both "on" colors hold 4.5:1. `AeroThemeData.onColor` picks white or ink for any custom accent by contrast.' },
      { type: 'h', text: 'Type scale' },
      { type: 'table', head: ['Step', 'Size / line height'], rows: [
        ['`xs`', '11.5 / 1.35'], ['`sm`', '13.5 / 1.38'], ['`base`', '15 / 1.4'], ['`lg`', '17.5 / 1.3'], ['`xl`', '20 / 1.25'],
        ['`2xl`', '24 / 1.2'], ['`3xl`', '32 / 1.15'], ['`4xl`', '40 / 1.1'], ['`5xl`', '56 / 1.0'],
      ] },
      { type: 'p', text: 'Sizes are logical pixels and scale with the system text size. Fonts default to the platform’s system font; Aero ships no font files.' },
      { type: 'h', text: 'Radii, spacing and elevation' },
      { type: 'list', items: [
        'Radii `sm` 6, `md` 10, `lg` 14, `xl` 18, `2xl` 24, `3xl` 32 in the minimal preset; the native presets round more.',
        'Spacing is a 4 px grid (`AeroSpacing.unit`).',
        'Elevations `sm`, `md`, `lg` are shadow stacks that get stronger in dark mode.',
      ] },
      { type: 'h', text: 'Motion' },
      { type: 'table', head: ['Token', 'Default'], rows: [
        ['`fast` / `normal` / `slow`', '120 / 220 / 360 ms'],
        ['`snappy` spring', 'stiffness 520, damping 42: press feedback'],
        ['`smooth` spring', 'stiffness 260, damping 30: tab thumbs, sheet detents'],
        ['`bouncy` spring', 'stiffness 340, damping 22: release overshoot'],
        ['`pressScale`', '0.97'],
      ] },
      { type: 'h', text: 'Overriding tokens' },
      { type: 'code', lang: 'dart', code: `final base = AeroThemeData.minimal();
AeroTheme(
  data: base.copyWith(
    colors: base.colors.copyWith(accent: const Color(0xFF0D9488)),
    radii: const AeroRadii(xl2: 20),
  ),
  child: child,
)` },
      { type: 'p', text: 'Themes nest: an inner `AeroTheme` overrides tokens for its subtree only.' },
    ],
  },
  {
    path: '/docs/themes',
    group: 'guides',
    title: 'Themes',
    description: 'Presets with light and dark variants, a theme scope that works in any app, and animated theme changes.',
    registry: 'core',
    source: 'packages/aero_kit/lib/src/core/theme.dart',
    blocks: [
      { type: 'h', text: 'Presets' },
      { type: 'table', head: ['Preset', 'Status', 'Direction'], rows: [
        ['`AeroPreset.minimal()`', 'Available', 'Restrained neutrals and one accent (blue by default).'],
        ['`AeroPreset.native()`', 'Available', 'Grouped backgrounds, rounder corners and system blue on iOS; tonal surfaces and stadium buttons on Android. A Flutter approximation, not native rendering.'],
        ['`AeroPreset.logbook()`', 'Available', 'For trackers and journals: a cool grey page, borderless white cards with 22 px corners, one blue for actions and green for done. The chart palette is one blue ramp. See the [Logbook screen](/docs/screens/logbook).'],
        ['Travel, Fitness, Luxury', 'Planned', 'Not implemented.'],
      ] },
      { type: 'p', text: 'A preset is a pair of `AeroThemeData`, light and dark. `AeroThemeMode.system` follows the device.' },
      { type: 'h', text: 'Using a theme' },
      { type: 'code', lang: 'dart', code: `// A new app
AeroApp(preset: AeroPreset.native(), home: const Home())

// Inside an existing MaterialApp or CupertinoApp
AeroTheme.preset(preset: AeroPreset.minimal(), mode: AeroThemeMode.dark, child: const Home())

// Read it
final theme = AeroTheme.of(context);
theme.colors.accent;` },
      { type: 'p', text: 'Without any `AeroTheme` above them, components fall back to the minimal preset in the platform brightness, so they never crash for lack of a theme.' },
      { type: 'h', text: 'Theme changes' },
      { type: 'p', text: '`AeroTheme` animates between themes over `motion.normal`: colors, radii and type sizes interpolate; discrete values switch halfway. Under reduced motion the switch is immediate.' },
      { type: 'h', text: 'Platform' },
      { type: 'p', text: 'A theme carries the `TargetPlatform` that `ios:` and `android:` variants match and that decides touch targets (44 on iOS, 48 on Android). It defaults to the running platform; pass `platform:` to a preset to preview the other one.' },
      { type: 'h', text: 'Material widgets' },
      { type: 'p', text: '`AeroApp` derives a Material `ThemeData` from the Aero colors (`AeroApp.materialBridge`) so a stray `TextField` does not clash. Aero components themselves draw no Material visuals.' },
    ],
  },
  {
    path: '/docs/motion',
    group: 'guides',
    title: 'Motion',
    description: 'Interruptible springs, press feedback, entrances and animated numbers that all respect reduced motion.',
    registry: 'core',
    source: 'packages/aero_kit/lib/src/core/motion.dart',
    hero: 'tabs-basic',
    blocks: [
      { type: 'h', text: 'Principles' },
      { type: 'list', items: [
        '**Interruptible.** Springs retarget from their current value and velocity; nothing restarts from zero.',
        '**Reduced motion is honoured.** When the system asks for less motion (or `AeroThemeData.reduceMotion` is true), scale and slide go away and every behaviour still works.',
        '**Cheap.** Animations rebuild only the widget that moves, behind an `AnimatedBuilder`.',
      ] },
      { type: 'h', text: 'Press feedback' },
      { type: 'code', lang: 'dart', code: `AeroPressable(
  onPressed: open,
  haptic: AeroHaptic.light,
  semanticLabel: 'Open trip',
  child: const TripCard(),
)

// or
const TripCard().pressable(onPressed: open)` },
      { type: 'p', text: '`AeroPressable` scales its child on the `snappy` spring while held and releases on `bouncy`. It handles hover, keyboard focus with a visible ring, Enter and Space, semantics, and exposes `pressed:`/`hover:`/`focus:` states to styles inside it.' },
      { type: 'h', text: 'Entrances' },
      { type: 'code', lang: 'dart', code: `const StatTile().animateIn(slide: 12, delay: const Duration(milliseconds: 60))` },
      { type: 'h', text: 'Animated numbers' },
      { type: 'code', lang: 'dart', code: `AeroAnimatedNumber(value: distance, fractionDigits: 1)` },
      { type: 'p', text: 'Counts to the new value with tabular figures and retargets mid-count. Screen readers hear only the final value.' },
      { type: 'h', text: 'Springs in your own code' },
      { type: 'code', lang: 'dart', code: `final c = AnimationController.unbounded(vsync: this);
c.springTo(1, AeroTheme.of(context).motion.smooth, velocity: c.velocity);` },
      { type: 'h', text: 'Haptics' },
      { type: 'p', text: 'Off unless a component opts in (`AeroHaptic.selection`, `light`, `medium`, `heavy`), played only on iOS and Android, never during scrolling, and switchable off globally with `AeroThemeData.hapticsEnabled`.' },
      { type: 'h', text: 'Measured performance' },
      { type: 'p', text: 'No device profiling has been done yet for this preview, so no frame-rate figures are claimed. Glass, which blurs and runs a shader, is the costliest thing Aero draws.' },
    ],
  },
  {
    path: '/docs/glass',
    group: 'guides',
    title: 'Glass',
    description: 'A translucent material modelled on iOS liquid glass: it bends the page at its rim, merges with its neighbours and gives under a finger. Cheaper tiers and a solid fallback are built in.',
    hero: 'glass-surfaces',
    registry: 'core',
    source: 'packages/aero_kit/lib/src/core/glass.dart',
    blocks: [
      { type: 'note', text: 'A shader bends the backdrop at the rim. On iOS, Android and macOS, Flutter runs it as a backdrop filter on Impeller. On Flutter web Aero draws the page behind each surface into an image and runs the same shader over that, so **the live previews on this site show the real lens**.' },
      { type: 'image', src: '/glass/lens.webp', width: 402, height: 420, alt: 'A floating navigation bar over photo cards. A clear lens, held between two items, bends the icon and label at its edge.', caption: 'The navigation bar while its selection is being dragged. Rendered with the lens on.' },
      { type: 'h', text: 'Components with glass' },
      { type: 'p', text: 'Some are always glass, some have a glass variant, and some turn to glass only under a finger. Each page shows its own and says how to turn it on.' },
      { type: 'glass' },
      { type: 'h', text: 'Three ways to use it' },
      { type: 'code', lang: 'dart', code: `// 1. As a utility on any AeroBox
AeroBox(className: 'glass rounded-full px-4 py-2', child: AeroText('Gate B12'))

// 2. As a variant on components
AeroButton('Share', variant: AeroButtonVariant.glass, onPressed: share)
AeroCard(variant: AeroCardVariant.glass, child: summary)
AeroBadge('Live', variant: AeroBadgeVariant.glass)
AeroInput.search(variant: AeroInputVariant.glass)
AeroTabs(glass: true, ...)            // glass track, lens thumb while dragged
showAeroSheet(context: context, glass: true, builder: ...)

// 3. As a widget
AeroGlass(
  material: AeroGlassMaterial.thick,
  borderRadius: BorderRadius.circular(24),
  padding: const EdgeInsets.all(16),
  child: details,
)` },
      { type: 'p', text: 'Always glass: the navigation bar, toasts and dialogs. The Switch knob becomes a lens while held, and the Checkbox rises under a clear lens while pressed.' },
      { type: 'demo', id: 'glass-map', title: 'Over a map', caption: 'Glass tabs (drag the thumb), a glass button and a glass bottom sheet.' },
      { type: 'p', text: 'Glass only shows over something: a photo, a map, video, a gradient. Over a flat page it reads as a pale panel, which is fine, but a solid `AeroCard` is cheaper there.' },
      { type: 'h', text: 'Turn on the lens' },
      { type: 'p', text: '`aero init` copies the shader. Flutter compiles only the shaders an app lists, so add it to `pubspec.yaml`. With `aero_kit` as a package dependency there is nothing to do. `aero doctor` tells you if it is missing; glass then draws without the bend.' },
      { type: 'code', lang: 'yaml', code: `flutter:
  shaders:
    - lib/aero/core/aero_glass.frag` },
      { type: 'p', text: 'The first surface loads the shader. To have it from the first frame, load it before `runApp`:' },
      { type: 'code', lang: 'dart', code: `WidgetsFlutterBinding.ensureInitialized();
await AeroGlass.precacheLiquid();` },
      { type: 'h', text: 'Merging' },
      { type: 'p', text: 'Give an `AeroGlassGroup` a `merge` distance and surfaces that come within it join, with a neck between them, and part again as they move away. Up to eight surfaces join. They share the first one’s material; a tinted surface stays separate on top.' },
      { type: 'image', src: '/glass/split.webp', width: 380, height: 260, alt: 'Three round glass buttons joined into one wavy shape over a mountain lake.', caption: 'The demo below, a tenth of a second after the tap. Rendered with the lens on.' },
      { type: 'demo', id: 'glass-split', title: 'Merge and part', caption: 'Tap the button: the three part from one drop of glass, and join again.' },
      { type: 'h', text: 'Soft edges' },
      { type: 'p', text: '`AeroSoftEdge` blurs and fades content toward one side, with no line where it starts. The [top bar](/docs/components/top-bar) and [scroll edge](/docs/components/scroll-edge) are built on it. `strength` fades it in, `wash` sets how much page color it adds, and `hold` keeps the first part at full strength.' },
      { type: 'code', lang: 'dart', code: `Positioned(
  left: 0, right: 0, top: 0, height: 96,
  child: AeroSoftEdge(edge: AxisDirection.up, strength: scrolled ? 1 : 0),
)` },
      { type: 'h', text: 'Touch' },
      { type: 'p', text: '`AeroGlassTouch` makes the glass inside it stretch toward a drag, spring back, and light up under the finger. Glass buttons and the navigation bar’s round button have it already. It only watches the pointer, so taps, focus and semantics are unchanged; under reduced motion the light stays and the stretch does not.' },
      { type: 'code', lang: 'dart', code: `AeroGlassTouch(
  child: AeroPressable(
    onPressed: openPlayer,
    child: AeroGlass(borderRadius: BorderRadius.circular(999), child: nowPlaying),
  ),
)` },
      { type: 'h', text: 'Materials' },
      { type: 'table', head: ['Material', 'Blur σ', 'Lightness behind it, light / dark', 'Use for'], rows: [
        ['`clear`', '0.4', '10–100 % / 8–96 %', 'Lenses, and icon buttons over photos. No contrast guarantee.'],
        ['`thin`', '4', '36–98 % / 10–56 %', 'Small controls over calm backgrounds.'],
        ['`regular`', '8', '52–98 % / 13–46 %', 'Bars, floating buttons, toasts, cards over photos. The default.'],
        ['`thick`', '18', '70–98 % / 12–32 %', 'Dialogs and anything with body text.'],
      ] },
      { type: 'p', text: 'Glass pulls the lightness of whatever is behind it into that range, so the page can go from black to white and foreground text on `regular` or `thick` stays readable. With the lens on, small surfaces blur about half as much as large ones. Pass `tint: AeroColor.accent` (or `bg-accent` with the utility) for colored glass; text on it switches to `onAccent`.' },
      { type: 'h', text: 'On phones' },
      { type: 'p', text: 'A backdrop blur reads the pixels behind the surface every frame it repaints, so cost grows with the number and size of glass surfaces on screen. Aero keeps that small:' },
      { type: 'list', items: [
        '**Glass where it earns it.** Components use glass for bars, floating controls and overlays, not for every row of a list.',
        '**Glass only while touched.** The Switch knob becomes a lens only while a finger is on it, and the navigation bar’s selection only while it is dragged; at rest it is a plain circle and reads no backdrop.',
        '**Shared backdrops.** Wrap surfaces that sit side by side and never overlap, such as a nav bar and a floating button, in `AeroGlassGroup` so they share one backdrop capture.',
        '**Stable layers.** Filters are cached per material and quality, and a surface’s shadow and rim repaint only when its size, shape or theme changes.',
        '**Quality tiers.** `AeroThemeData.glassQuality` is `liquid` by default, and draws as `full` where there is no lens. `full` never bends. `reduced` drops the face tone for a flat tint and blurs at 60 % of the radius; `solid` turns off backdrop sampling everywhere and draws an opaque surface.',
      ] },
      { type: 'code', lang: 'dart', code: `AeroApp(
  theme: AeroThemeData.minimal().copyWith(glassQuality: AeroGlassQuality.reduced),
  home: const Home(),
)` },
      { type: 'note', tone: 'warn', text: 'Aero has not been profiled on physical devices yet, so there are no frame-time figures here. If a screen drops frames, try `reduced`, fewer glass surfaces, or `AeroGlassGroup`, and measure in profile mode.' },
      { type: 'h', text: 'Accessibility' },
      { type: 'list', items: [
        'When the system asks for higher contrast (`MediaQuery.highContrast`), glass draws as `solid` automatically.',
        '`regular` and `thick` hold their lightness to a range where the theme’s foreground reads over any page. `thin` and `clear` do not: use them for icons and lenses, and test over your busiest content.',
        'Avoid `text-muted` on glass: a grey that reads on a solid surface can vanish over a light photo under dark glass. Fade the foreground instead (`opacity-80`); glass tabs do this for idle labels.',
        'Inside an `AeroPressable`, the rim and sheen brighten while pressed; glass buttons grow slightly instead of shrinking. Under reduced motion the size does not change.',
      ] },
      { type: 'h', text: 'Limits' },
      { type: 'list', items: [
        'On native platforms the lens needs Impeller. Where Skia draws, glass has no bend and surfaces do not merge.',
        'On Flutter web the lens redraws the page behind it into an image each time it paints, so each surface costs more than on native. HTML platform views do not show through it.',
        'Inside a fading `Opacity` there is no backdrop to read, so glass shows a plain frosted tone until the fade ends.',
        'It is not Apple’s Liquid Glass and uses no Apple API. Turning a button into a menu, and cutouts, are planned.',
        'A grouped surface does not blur another grouped surface: all surfaces in an `AeroGlassGroup` see the backdrop as it was before the first of them painted.',
        'Platform views (maps and web views embedded natively) are blurred only where Flutter supports it; see Flutter’s notes on `BackdropFilter` with platform views.',
      ] },
      { type: 'props', title: 'AeroGlass', rows: [
        { name: 'child', type: 'Widget?', description: 'Content. Text and icons default to the foreground (or `onAccent` on accent glass).' },
        { name: 'material', type: 'AeroGlassMaterial', default: 'regular', description: '`clear`, `thin`, `regular` or `thick`.' },
        { name: 'borderRadius', type: 'BorderRadius', default: 'zero', description: 'The shape. Use a large radius for capsules.' },
        { name: 'tint', type: 'AeroColor?', description: 'Colors the glass; `null` leaves it neutral.' },
        { name: 'padding', type: 'EdgeInsetsGeometry?', description: 'Inside the glass.' },
        { name: 'shadow', type: 'bool', default: 'true', description: 'A soft shadow painted only outside the shape, so it never darkens the glass.' },
        { name: 'quality', type: 'AeroGlassQuality?', description: 'Overrides the theme for this surface.' },
      ] },
      { type: 'h', text: 'Credits' },
      { type: 'p', text: 'The code is Aero’s own. The look, the merging and the touch response are modelled on [liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets) by Sebastian Degenaar, whose measurements of iOS set the fold, tones and rim, and on [liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer) by Tim Lehmann for whynotmake.it. Both are open source; their notices are in `THIRD_PARTY_NOTICES.md`.' },
      { type: 'related', slugs: ['/docs/styling', '/docs/components/nav-bar', '/docs/components/switch'] },
    ],
  },
  {
    path: '/docs/accessibility',
    group: 'guides',
    title: 'Accessibility',
    description: 'What every Aero component guarantees for screen readers, keyboards, text scaling, touch targets, contrast and reduced motion.',
    blocks: [
      { type: 'h', text: 'Guarantees' },
      { type: 'table', head: ['Area', 'What Aero does'], rows: [
        ['Screen readers', 'Buttons announce as buttons with enabled state; loading buttons add the hint "Loading"; tabs use the tab and tab-bar roles with selected state; sheets are named route scopes with a dismiss action.'],
        ['Keyboard', 'Everything pressable is focusable, shows a 2 px accent focus ring and activates with Enter and Space. Tabs are one tab stop driven by arrows, Home and End. Escape dismisses sheets.'],
        ['Touch targets', 'Never below the theme’s `minTouchTarget`: 44 on iOS, 48 on Android, even for small buttons.'],
        ['Text scaling', 'Sizes scale with the system setting; buttons grow instead of clipping; long labels truncate with an ellipsis.'],
        ['Contrast', 'Text roles meet WCAG AA in every preset, checked by tests.'],
        ['Reduced motion', 'Scale, slide and springs give way to fades or instant changes; behaviour is unchanged.'],
        ['Icon-only buttons', '`AeroIconButton` requires a `semanticLabel`.'],
      ] },
      { type: 'h', text: 'Your part' },
      { type: 'list', items: [
        'Give pressable cards a `semanticLabel` when their text alone does not say where they go.',
        'Keep color out of the only channel for meaning: pair status colors with words.',
        'Test with TalkBack and VoiceOver on a device; the automated tests cover semantics trees, not real assistive technology.',
      ] },
    ],
  },
  {
    path: '/docs/platform-support',
    group: 'guides',
    title: 'Platform support',
    description: 'Where Aero runs, what is adaptive, and what is not native.',
    blocks: [
      { type: 'table', head: ['Platform', 'Status', 'Notes'], rows: [
        ['iOS', 'Primary target', 'Native preset approximates iOS styling in Flutter. Not yet tested on a physical device for this preview.'],
        ['Android', 'Primary target', 'Native preset approximates Android styling; 48 dp touch targets. Not yet tested on a physical device.'],
        ['Web', 'Supported', 'The live previews on this site are the Flutter web build of the showcase.'],
        ['macOS, Windows, Linux', 'Works', 'No platform-specific tuning yet.'],
      ] },
      { type: 'h', text: 'Native rendering' },
      { type: 'p', text: 'Every Aero component is drawn by Flutter. There are no platform views and no SwiftUI or Jetpack Compose bridges in this release; optional native bridges are planned and will sit behind explicit APIs with feature detection. Aero does not render Apple’s Liquid Glass and never presents a blur as if it were.' },
      { type: 'h', text: 'Haptics' },
      { type: 'p', text: 'Played through Flutter’s `HapticFeedback` on iOS and Android only; silent elsewhere.' },
    ],
  },
]

export const RESOURCES: Page[] = [
  {
    path: '/docs/cli',
    group: 'resources',
    title: 'CLI',
    description: 'init, list, add, diff and doctor: copy components into your app without ever silently overwriting your changes.',
    blocks: [
      { type: 'note', tone: 'warn', text: 'The CLI is not published. Activate it from a checkout: `dart pub global activate --source path packages/aero_cli`.' },
      { type: 'h', text: 'Commands' },
      { type: 'table', head: ['Command', 'What it does'], rows: [
        ['`aero init`', 'Finds the Flutter project root, writes `aero.json`, and installs the core into `lib/aero/`. Your app is not otherwise touched.'],
        ['`aero list`', 'Lists registry items and which are installed.'],
        ['`aero add <items…>`', 'Resolves dependencies transitively, prints the plan, and copies the files.'],
        ['`aero diff <item>`', 'Shows how your copy differs from the registry version.'],
        ['`aero doctor`', 'Checks the project, the config, the registry and whether installed files were modified.'],
      ] },
      { type: 'h', text: 'Flags' },
      { type: 'table', head: ['Flag', 'Effect'], rows: [
        ['`--dry-run`', 'Print the plan; write nothing.'],
        ['`--overwrite`', 'Replace files that differ from the registry. Without it, conflicts stop the install and list the files.'],
      ] },
      { type: 'h', text: 'Safety' },
      { type: 'list', items: [
        'Writes stay inside the project root; manifest paths with `..` or absolute paths are rejected.',
        'Files you changed are detected and never replaced without `--overwrite`.',
        'The CLI runs no remote scripts. In this release it reads only the local registry in the checkout.',
      ] },
      { type: 'code', lang: 'bash', title: 'terminal', code: 'aero add bottom-sheet --dry-run\naero add bottom-sheet\naero diff bottom-sheet' },
    ],
  },
  {
    path: '/docs/registry',
    group: 'resources',
    title: 'Registry',
    description: 'One versioned manifest describes every installable item: files, destinations, dependencies, platforms and examples.',
    blocks: [
      { type: 'p', text: 'The manifest lives at `registry/registry.json` in the repository. The CLI installs from it, and this site generates install commands, component metadata, the sidebar and the machine-readable items below from it.' },
      { type: 'h', text: 'Item fields' },
      { type: 'table', head: ['Field', 'Meaning'], rows: [
        ['`id`', 'What you pass to `aero add`.'],
        ['`type`', '`core` or `component`.'],
        ['`files[]`', '`source` (path in the repository) and `target` (path under `lib/aero/`).'],
        ['`dependencies`', 'pub packages the item needs. Empty for everything in this release.'],
        ['`registryDependencies`', 'Other items installed first. Cycles are rejected.'],
        ['`platforms`', 'Where the item is supported.'],
        ['`examples`', 'Demo ids shown on its docs page.'],
        ['`version`, `status`', 'Every item is `0.1.0`, `experimental`.'],
      ] },
      { type: 'h', text: 'Machine-readable items' },
      { type: 'p', text: 'Each item is published by this site as JSON with its file contents included, at `/r/<id>.json`: [/r/button.json](/r/button.json), [/r/core.json](/r/core.json).' },
    ],
  },
  {
    path: '/docs/ai-agents',
    group: 'resources',
    title: 'AI agents',
    description: 'Plain-text indexes and per-page Markdown so coding agents can find the right component and use it correctly, with no external service.',
    blocks: [
      { type: 'h', text: 'Files for agents' },
      { type: 'table', head: ['Path', 'Contents'], rows: [
        ['[/llms.txt](/llms.txt)', 'A short index of every page with one-line descriptions.'],
        ['[/llms-full.txt](/llms-full.txt)', 'Every page in one Markdown file.'],
        ['`/docs/<page>.md`', 'Each page as Markdown; the Markdown button on every page links to it.'],
        ['`/r/<id>.json`', 'Registry items with source.'],
      ] },
      { type: 'h', text: 'Rules worth giving an agent' },
      { type: 'list', items: [
        'Install with `aero add <id>`; run with `--dry-run` first and never pass `--overwrite` without asking.',
        'Use semantic color roles (`bg-surface`, `text-muted`), not hex values.',
        'Icon-only buttons need `semanticLabel`.',
        'Only the utilities on the [Styling](/docs/styling) page exist; unknown ones are ignored.',
        'Components marked planned do not exist yet; do not import them.',
      ] },
      { type: 'h', text: 'Planned' },
      { type: 'p', text: 'A read-only MCP server (`search_components`, `get_component`, `get_examples`, `get_design_tokens`, `get_platform_support`) is planned. It is not available yet.' },
    ],
  },
]
