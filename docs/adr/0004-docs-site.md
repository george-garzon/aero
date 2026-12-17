# ADR 0004: Docs site follows the Liquid Glass format, in original code

- Status: accepted · 2026-12-15

## Decision

`apps/docs` is a Vite + React 19 + Tailwind CSS v4 site with a small in-house router
and a prerender step. Its layout follows the reference project
(github.com/bilalgursen/liquid-glass, commit ce60ac15, MIT): one framed 1320 px column
with rails, a compact header dock, sidebar + article + "On this page" rail, and
demo-first component pages.

## Why not reuse the reference's code directly

The reference runs on TanStack Start, a nightly Nitro build and a beta UI SDK, and its
shell is tied to its WebGL glass engine, bilingual content model and sponsor system.
Adapting it would mean carrying all of that. We rebuilt the shell in original code;
adapted design tokens are credited in `apps/docs/THIRD_PARTY_NOTICES.md`.

## Previews

Interactive previews are the real Flutter showcase compiled for the web and embedded as
a lazily loaded iframe (`/preview/?demo=<id>&theme=…&embed=1`), one live at a time. The
only cross-frame messages are a validated, same-origin theme message and a ready signal.
