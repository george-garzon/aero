import type { Block } from './types'

/**
 * The components that draw on glass. Each gets a Glass section at the top of its page and a tile on
 * the Glass page. Pictures come from the real renderer: tooling/glass_shots.sh.
 */
type GlassEntry = { text: string; alt: string; width: number; height: number; clip?: true; demo?: string }

const ENTRIES: Record<string, GlassEntry> = {
  button: {
    text: '`variant: AeroButtonVariant.glass` floats a button over photos, maps and video. It stretches toward a drag, lights up under the finger and springs back.',
    alt: 'A glass button stretched up and to the right, beside a round glass button, over a mountain lake.',
    width: 360,
    height: 200,
    clip: true,
    demo: 'glass-surfaces',
  },
  card: {
    text: '`variant: AeroCardVariant.glass` lets a photo or a map show through the card. `className: \'glass-thick\'` makes it calmer under longer text.',
    alt: 'A glass card over a mountain at dusk, which blurs inside it and bends at its edge.',
    width: 360,
    height: 240,
    demo: 'glass-surfaces',
  },
  tabs: {
    text: 'With `glass: true` the track is glass, and the thumb becomes a clear lens while you drag it. There is a live one [below](#glass-tabs-over-a-map).',
    alt: 'Glass tabs over an aerial photo of a beach, with a clear lens held between Map and Transit.',
    width: 360,
    height: 170,
    clip: true,
  },
  'bottom-sheet': {
    text: '`showAeroSheet(glass: true)` opens the sheet on thick glass over a lighter scrim, floating just off the edges of the screen.',
    alt: 'A glass bottom sheet with a flight fare. The mountain photo behind shows softly through it.',
    width: 360,
    height: 480,
  },
  badge: {
    text: '`variant: AeroBadgeVariant.glass`, on thin glass, for photos, maps and video.',
    alt: 'Three small glass badges over an aerial photo of a beach.',
    width: 360,
    height: 150,
    demo: 'glass-surfaces',
  },
  switch: {
    text: 'Every switch has this, with nothing to turn on: while a finger is down, the knob is a clear lens and the track shows through it.',
    alt: 'Two switches on a glass card. The first is held halfway, its knob a clear lens over the track.',
    width: 360,
    height: 172,
    clip: true,
    demo: 'switch-glass',
  },
  checkbox: {
    text: 'Every checkbox has this, with nothing to turn on: while a finger is down, the box rises under a clear lens. The check stays sharp in the middle.',
    alt: 'Two checkboxes on a glass card. The second is held, under a clear rounded lens.',
    width: 360,
    height: 172,
    clip: true,
    demo: 'checkbox-glass',
  },
  input: {
    text: '`variant: AeroInputVariant.glass`, also on `AeroInput.search`, for a field that floats over a map or a photo.',
    alt: 'A glass search field over a mountain photo.',
    width: 360,
    height: 170,
    demo: 'glass-surfaces',
  },
  dialog: {
    text: 'Dialogs are always on thick glass. Add `glass` or `glass-thin` to `className` for a lighter one.',
    alt: 'A dialog on thick glass asking whether to cancel a trip.',
    width: 360,
    height: 420,
  },
  toast: {
    text: 'Toasts are always on glass. Older ones tuck behind the newest as blank slivers of its size. `className: \'glass-thin\'` or `\'glass-thick\'` changes the material.',
    alt: 'A glass toast at the top of a mountain photo, saying a seat is saved.',
    width: 360,
    height: 240,
  },
  'nav-bar': {
    text: 'The floating bar is glass. Drag along it and the selection lifts into a clear lens that bends the icons it passes.',
    alt: 'A floating glass navigation bar with a clear lens over Saved.',
    width: 402,
    height: 300,
    clip: true,
  },
  slider: {
    text: 'With `glass: true` the thumb becomes a clear lens while you drag it, on `AeroSlider` and `AeroRangeSlider`.',
    alt: 'Two sliders on a glass card. The first thumb is held and is a clear lens over the track.',
    width: 360,
    height: 226,
    clip: true,
    demo: 'slider-glass',
  },
  stepper: {
    text: '`variant: AeroStepperVariant.glass` for steppers over photos and maps.',
    alt: 'A glass stepper showing 2, over an aerial photo of a beach.',
    width: 360,
    height: 119,
    demo: 'stepper-glass',
  },
  'toggle-group': {
    text: '`variant: AeroToggleGroupVariant.glass` puts the group on glass, with accent pills for what is on.',
    alt: 'Three icon toggles on glass, the first one on.',
    width: 360,
    height: 119,
    demo: 'toggle-group-glass',
  },
  select: {
    text: '`variant: AeroInputVariant.glass` makes the field glass, and `glassSheet: true` opens its list on a glass sheet.',
    alt: 'A list of cities on a glass sheet, over the glass field that opened it.',
    width: 360,
    height: 480,
    demo: 'select-glass',
  },
  chips: {
    text: '`variant: AeroChipVariant.glass`, on a chip or a whole `AeroChipGroup`. Chosen chips are tinted glass.',
    alt: 'Four glass chips over a mountain photo, one of them chosen and tinted.',
    width: 360,
    height: 136,
    demo: 'chips-glass',
  },
  popover: {
    text: 'Popovers are on glass unless you pass `glass: false`.',
    alt: 'A glass popover with a flight fare under its button.',
    width: 360,
    height: 300,
  },
  menu: {
    text: 'Menus are on glass unless you pass `glass: false`.',
    alt: 'A glass menu with three actions under its button.',
    width: 360,
    height: 330,
  },
  tooltip: {
    text: '`glass: true` draws the label on thin glass instead of the solid one.',
    alt: 'A glass tooltip reading Share trip, above a round glass button.',
    width: 360,
    height: 200,
  },
  'context-menu': {
    text: 'The menu is on glass unless you pass `glass: false`. The page behind it blurs.',
    alt: 'A glass context menu under the card that opened it, over a blurred page.',
    width: 360,
    height: 420,
  },
  'action-sheet': {
    text: 'The sheet is thick glass unless you pass `glass: false`; its groups are a light shade on top.',
    alt: 'A glass action sheet with two actions and a cancel button.',
    width: 360,
    height: 480,
  },
  accordion: {
    text: '`AeroExpandableCard` takes the card variants, so `variant: AeroCardVariant.glass` puts it on glass. The accordion itself has no glass.',
    alt: 'An open expandable card on glass over a mountain photo.',
    width: 360,
    height: 240,
  },
  'top-bar': {
    text: 'The bar is clear at the top of the page. As content scrolls under it, a blur fades in with no hard edge, and round glass buttons float on top. `glass: AeroTopBarGlass.always` and `never` fix it either way.',
    alt: 'A top bar with round glass buttons. Photo cards blur and fade as they scroll under it.',
    width: 402,
    height: 300,
  },
  scaffold: {
    text: 'The body scrolls under both bars, so it blurs under the top bar and shows through the glass navigation bar.',
    alt: 'A list of photo cards blurring under a top bar and a floating glass navigation bar.',
    width: 360,
    height: 480,
  },
  carousel: {
    text: '`AeroPageDots(glass: true)` puts the page dots on a small glass capsule, for dots over a photo.',
    alt: 'Page dots on a small glass capsule over a mountain photo.',
    width: 360,
    height: 200,
  },
  refresh: {
    text: 'The progress disc is thin glass. `bg-*` in `className` tints it.',
    alt: 'A small glass disc with a progress ring above two glass cards.',
    width: 360,
    height: 300,
  },
  stat: {
    text: '`variant: AeroStatVariant.glass`, for a key number over a photo or a map.',
    alt: 'A distance of 8.4 kilometres on a glass card.',
    width: 360,
    height: 175,
    demo: 'stat-glass',
  },
  'session-bar': {
    text: 'The bar is a glass capsule. `bg-*` in `className` tints it.',
    alt: 'A glass session bar with a timer, a play button and a discard button.',
    width: 360,
    height: 170,
  },
  toolbar: {
    text: 'The toolbar is glass. `bg-*` in `className` tints it.',
    alt: 'A glass toolbar with three actions over a mountain photo.',
    width: 360,
    height: 200,
  },
}

const slugOf = (path: string) => path.replace('/docs/components/', '')

export const glassEntry = (path: string): (GlassEntry & { src: string }) | undefined => {
  const e = ENTRIES[slugOf(path)]
  return e && { ...e, src: `/glass/${slugOf(path)}.webp` }
}

export function glassBlocks(path: string): Block[] {
  const e = glassEntry(path)
  if (!e) return []
  return [
    { type: 'h', text: 'Glass' },
    { type: 'p', text: e.text },
    {
      type: 'image',
      src: e.src,
      clip: e.clip && `/glass/${slugOf(path)}-clip.webp`,
      alt: e.alt,
      width: e.width,
      height: e.height,
      caption: `${e.clip ? 'Recorded' : 'Drawn'} by the app renderer, with the [lens](/docs/glass) on.`,
    },
    ...(e.demo ? [{ type: 'demo', id: e.demo, title: 'Try it', caption: e.clip && e.demo !== 'glass-surfaces' ? 'Hold or drag it to see the lens.' : 'Live, with the same lens.' } as Block] : []),
  ]
}
