#!/usr/bin/env bash
# End-to-end check of the CLI: a fresh Flutter app, `aero init`, `aero add`
# for every component, then `flutter analyze` and a widget test that uses the
# installed source. Usage: tooling/e2e_cli.sh [work-dir]
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
work="${1:-$(mktemp -d)}"
app="$work/aero_e2e_app"
aero() { (cd "$app" && dart run "$repo/packages/aero_cli/bin/aero.dart" "$@"); }

rm -rf "$app"
flutter create --empty --platforms=web --project-name aero_e2e_app "$app" >/dev/null
echo "== aero init";            aero init
echo "== aero add (dry run)";   aero add dialog --dry-run
echo "== aero add dialog";      aero add dialog   # pulls in button
echo "== aero add";             aero add card tabs bottom-sheet badge switch checkbox input skeleton toast nav-bar area-chart
# What the CLI asks for: list the glass shader so Flutter compiles it.
printf '\n  shaders:\n    - lib/aero/core/aero_glass.frag\n' >> "$app/pubspec.yaml"
echo "== aero list";            aero list
echo "== aero doctor";          aero doctor

mkdir -p "$app/test"
cat > "$app/test/installed_test.dart" <<'DART'
import 'dart:ui' as ui;

import 'package:aero_e2e_app/aero/aero.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the glass shader is bundled and loads', (tester) async {
    expect(await tester.runAsync(AeroGlass.precacheLiquid), isTrue);
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('installed components work', (tester) async {
    var taps = 0;
    var on = false;
    await tester.pumpWidget(AeroApp(
      home: Center(
        child: AeroBox(className: 'gap-4 p-4 bg-surface rounded-2xl', children: [
          AeroButton('Book', onPressed: () => taps++),
          const AeroCard(child: AeroText('Lisbon', className: 'text-lg font-semibold')),
          const AeroBox(className: 'glass rounded-full p-3', child: AeroBadge('On time')),
          AeroSwitch(value: on, onChanged: (v) => on = v, semanticLabel: 'Alerts'),
          const SizedBox(width: 300, child: AeroInput.search()),
        ]),
      ),
    ));
    await tester.tap(find.text('Book'));
    expect(taps, 1);
    await tester.tap(find.byType(AeroSwitch));
    expect(on, isTrue);
    expect(find.byType(AeroGlass), findsWidgets);
  });
}
DART
echo "== flutter analyze"; (cd "$app" && flutter analyze)
echo "== flutter test";    (cd "$app" && flutter test && flutter test --enable-impeller)
echo "E2E OK: $app"
