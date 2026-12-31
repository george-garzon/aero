#!/usr/bin/env bash
# Draws the glass pictures and clips in the docs with the real lens and writes
# them to apps/docs/public/glass. Needs img2webp and cwebp (brew install webp).
# Usage: tooling/glass_shots.sh [work-dir]
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
work="${1:-$(mktemp -d)}"
out="$repo/apps/docs/public/glass"
mkdir -p "$work" "$out"
(cd "$repo/apps/showcase" && AERO_SHOTS="$work" flutter test --no-pub --enable-impeller test/glass_shots_test.dart)

for png in "$work"/*.png; do
  cwebp -quiet -q 88 "$png" -o "$out/$(basename "$png" .png).webp"
done
# Clips play once; the page restarts them. 33 ms a frame.
for clip in "$work"/clips/*/; do
  name="$(basename "$clip")"
  img2webp -loop 1 -kmax 30 -lossy -q 82 -m 4 -d 33 "$clip"*.png -o "$out/$name-clip.webp" >/dev/null &
  cwebp -quiet -q 90 "$clip$(cat "$clip/still.txt").png" -o "$out/$name.webp"
done
wait
