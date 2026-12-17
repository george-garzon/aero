# ADR 0002: Typed styles first, class strings as sugar

- Status: accepted · 2026-12-15

## Decision

`AeroStyle` is an immutable, mergeable value with nullable fields and conditional
`variants`. `AeroStyle.parse('bg-surface p-4 dark:bg-elevated')` produces the same
value. Parsing happens at runtime, cached in an LRU map (512 entries).

## Grammar

`[variant:]*utility`. Variants: `dark light ios android web sm md lg pressed
(active) hover focus disabled selected`. The utility list is
`aeroUtilityExamples` in `style.dart` and the docs' Styling page.

Precedence, lowest first: component defaults, `className`, `style:`. Within a
string, a later utility wins over an earlier one for the same property;
variant utilities apply after all unconditional ones, in source order.

Deliberate differences from CSS/Tailwind: boxes are Flutter `Flex`es (vertical
by default, hugging their content, cross-axis `start` rather than `stretch`);
`pl`/`pr` are directional (start/end); breakpoints are window-size classes
(sm ≥ 600, md ≥ 840, lg ≥ 1200). Unknown utilities are ignored and reported
once in debug builds with the closest known name.

## Why not compile-time generation

No measurement shows parsing to be a bottleneck: a class string is parsed once
and cached, and resolution is a few field merges. A builder/macro step would add
tooling weight for no measured gain. Revisit with profile-mode numbers.

## Rebuild cost

A box depends on window width only if it uses a breakpoint variant, and on
interaction state only if it uses a state variant, so ordinary boxes do not
rebuild on resize or press.
