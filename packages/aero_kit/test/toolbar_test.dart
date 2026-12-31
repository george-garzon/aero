import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

AeroToolbarAction _action(String label, VoidCallback? onPressed, {bool? toggled, Widget? activeIcon}) =>
    AeroToolbarAction(
      icon: const Icon(Icons.pause_rounded),
      activeIcon: activeIcon,
      label: label,
      toggled: toggled,
      onPressed: onPressed,
    );

List<AeroToolbarAction> _session({bool paused = false}) => [
  AeroToolbarAction(icon: const Icon(Icons.swap_vert_rounded), label: 'Reverse', onPressed: () {}),
  AeroToolbarAction(
    icon: const Icon(Icons.pause_rounded),
    activeIcon: const Icon(Icons.play_arrow_rounded),
    toggled: paused,
    label: 'Pause',
    onPressed: () {},
  ),
  AeroToolbarAction(
    icon: const Icon(Icons.add_rounded),
    label: 'Add chapter',
    tone: AeroToolbarTone.accent,
    onPressed: () {},
  ),
  AeroToolbarAction(
    icon: const Icon(Icons.delete_outline_rounded),
    label: 'Delete',
    tone: AeroToolbarTone.destructive,
    onPressed: () {},
  ),
];

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label && w.properties.button == true);

double _opacityOf(WidgetTester tester, IconData icon) =>
    tester.widget<Opacity>(find.ancestor(of: find.byIcon(icon), matching: find.byType(Opacity)).first).opacity;

Widget _page({required bool showLabels}) => Stack(
  children: [
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 1; i < 16; i++)
          AeroCard(
            className: 'mb-3',
            child: AeroText('Chapter $i', className: 'font-semibold'),
          ),
      ],
    ),
    Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: AeroToolbar(actions: _session(), showLabels: showLabels),
    ),
  ],
);

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('tapping runs the action; null disables it', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      harness(AeroToolbar(actions: [_action('Add', () => log.add('add')), _action('Delete', null)])),
    );
    await tester.tap(_button('Add'));
    await tester.tap(_button('Delete'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(log, ['add']);
  });

  testWidgets('announces label, toggle and disabled state once', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      harness(
        AeroToolbar(
          semanticLabel: 'Session',
          showLabels: true,
          actions: [_action('Pause', () => taps++, toggled: true), _action('Delete', null)],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Session'), findsOneWidget);
    expect(
      tester.getSemantics(_button('Pause')),
      matchesSemantics(
        label: 'Pause',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(_button('Delete')),
      matchesSemantics(label: 'Delete', isButton: true, hasEnabledState: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Pause'));
    expect(taps, 1);
    handle.dispose();
  });

  for (final dir in TextDirection.values) {
    testWidgets('arrows move focus, skip disabled and stop at the ends (${dir.name})', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        harness(
          Directionality(
            textDirection: dir,
            child: AeroToolbar(
              actions: [
                _action('A', () => log.add('a')),
                _action('B', null),
                _action('C', () => log.add('c')),
              ],
            ),
          ),
        ),
      );
      final ltr = dir == TextDirection.ltr;
      final forward = ltr ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft;
      final back = ltr ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(forward);
      await tester.sendKeyEvent(forward);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(back);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(log, ['c', 'a']);
    });
  }

  testWidgets('keyboard focus shows a ring and the tooltip', (tester) async {
    await tester.pumpWidget(harness(AeroToolbar(actions: [_action('Add', () {})])));
    Finder ring() => find.byWidgetPredicate(
      (w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).border?.top.width == 2,
    );
    expect(ring(), findsNothing);
    expect(find.text('Add'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring(), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('six actions keep the minimum hit area on a phone', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      harness(AeroToolbar(actions: [for (var i = 0; i < 6; i++) _action('Action $i', () {})])),
    );
    for (final e in find.byType(AeroPressable).evaluate()) {
      expect(e.size!.width, greaterThanOrEqualTo(44));
      expect(e.size!.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('toggling crossfades the icons, and can be interrupted', (tester) async {
    Widget at(bool paused) => harness(AeroToolbar(actions: _session(paused: paused)));
    await tester.pumpWidget(at(false));
    expect(_opacityOf(tester, Icons.play_arrow_rounded), 0);
    await tester.pumpWidget(at(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final mid = _opacityOf(tester, Icons.play_arrow_rounded);
    expect(mid, inExclusiveRange(0, 1));
    await tester.pumpWidget(at(false));
    expect(_opacityOf(tester, Icons.play_arrow_rounded), closeTo(mid, 0.01));
    await tester.pumpAndSettle();
    expect(_opacityOf(tester, Icons.play_arrow_rounded), closeTo(0, 0.01));
    expect(_opacityOf(tester, Icons.pause_rounded), closeTo(1, 0.01));
  });

  testWidgets('reduced motion swaps icons at once', (tester) async {
    Widget at(bool paused) => harness(AeroToolbar(actions: _session(paused: paused)), systemReduceMotion: true);
    await tester.pumpWidget(at(false));
    await tester.pumpWidget(at(true));
    await tester.pump();
    expect(_opacityOf(tester, Icons.play_arrow_rounded), 1);
    expect(_opacityOf(tester, Icons.pause_rounded), 0);
  });

  testWidgets('heightOf matches the laid-out bar, with and without safe area', (tester) async {
    _phone(tester);
    for (final safe in [true, false]) {
      late double height;
      await tester.pumpWidget(
        harness(
          MediaQuery(
            data: const MediaQueryData(size: Size(390, 844), padding: EdgeInsets.only(bottom: 34)),
            child: Builder(
              builder: (context) {
                height = AeroToolbar.heightOf(context, safeArea: safe);
                return AeroToolbar(actions: _session(), safeArea: safe);
              },
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AeroToolbar)).height, height);
      expect(height, safe ? 102 : 80);
    }
  });

  testWidgets('follows the theme glass quality', (tester) async {
    for (final q in AeroGlassQuality.values) {
      await tester.pumpWidget(
        harness(
          AeroToolbar(actions: _session()),
          theme: AeroThemeData.logbook(platform: TargetPlatform.iOS).copyWith(glassQuality: q),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<BackdropFilter>(find.bySubtype<BackdropFilter>()).enabled, q != AeroGlassQuality.solid);
    }
  });

  testWidgets('actions can be added and removed', (tester) async {
    for (final n in [2, 5, 1]) {
      await tester.pumpWidget(
        harness(AeroToolbar(actions: [for (var i = 0; i < n; i++) _action('Action $i', () {})])),
      );
      expect(find.byType(AeroPressable), findsNWidgets(n));
    }
    expect(tester.takeException(), isNull);
  });

  final themes = {
    'logbook light': AeroThemeData.logbook(platform: TargetPlatform.iOS),
    'logbook dark': AeroThemeData.logbook(brightness: Brightness.dark, platform: TargetPlatform.iOS),
    'native': AeroThemeData.native(platform: TargetPlatform.iOS),
  };
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('renders at 390 wide in $name with 1.5x text', (tester) async {
      _phone(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final labels in [false, true]) {
        await tester.pumpWidget(harness(_page(showLabels: labels), theme: theme));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
