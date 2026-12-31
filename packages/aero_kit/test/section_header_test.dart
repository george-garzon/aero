import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _prominent = AeroSectionHeaderVariant.prominent;

Widget _gallery({VoidCallback? onAction}) => SizedBox(
  width: 360,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AeroSectionHeader(title: 'Days', detail: 'Mar 4 to Jun 3'),
      const AeroCard(child: AeroText('Read 20 pages.')),
      const SizedBox(height: 20),
      AeroSectionHeader(
        title: 'My routes',
        variant: _prominent,
        actionLabel: 'New',
        actionIcon: const Icon(IconData(0x2b)),
        onAction: onAction ?? () {},
      ),
      const AeroCard(child: AeroText('2 routes saved')),
      const SizedBox(height: 20),
      AeroSectionHeader(title: 'Recent runs', variant: _prominent, actionLabel: 'See all', onAction: onAction ?? () {}),
      const AeroCard(child: AeroText('River loop')),
    ],
  ),
);

BoxDecoration _pill(WidgetTester tester) =>
    tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration! as BoxDecoration;

BoxDecoration _ring(WidgetTester tester) =>
    tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).foregroundDecoration! as BoxDecoration;

void main() {
  testWidgets('quiet is muted and inset; prominent is larger, in ink, at the edge', (tester) async {
    final theme = AeroThemeData.logbook(platform: TargetPlatform.iOS);
    Future<(TextStyle, double)> pump(AeroSectionHeaderVariant v) async {
      await tester.pumpWidget(
        harness(
          SizedBox(
            width: 300,
            child: AeroSectionHeader(title: 'Days', variant: v),
          ),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      final left = tester.getTopLeft(find.text('Days')).dx - tester.getTopLeft(find.byType(AeroSectionHeader)).dx;
      return (tester.widget<Text>(find.text('Days')).style!, left);
    }

    final (quiet, quietInset) = await pump(AeroSectionHeaderVariant.quiet);
    expect(quiet.color, theme.colors.muted);
    expect(quietInset, 16);
    final (loud, loudInset) = await pump(_prominent);
    expect(loud.color, theme.colors.foreground);
    expect(loudInset, 0);
    expect(loud.fontSize, greaterThan(quiet.fontSize!));
    expect(loud.fontWeight, FontWeight.w600);
  });

  testWidgets('className then style override the defaults', (tester) async {
    await tester.pumpWidget(
      harness(
        const AeroSectionHeader(
          title: 'Days',
          className: 'text-accent text-xl px-0',
          style: AeroStyle(foreground: AeroColor.success),
        ),
      ),
    );
    final theme = AeroThemeData.minimal(platform: TargetPlatform.iOS);
    final text = tester.widget<Text>(find.text('Days')).style!;
    expect(text.color, theme.colors.success);
    expect(text.fontSize, 20);
    expect(tester.getTopLeft(find.text('Days')).dx, tester.getTopLeft(find.byType(AeroSectionHeader)).dx);
  });

  testWidgets('title is a heading; the action names its section', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      harness(AeroSectionHeader(title: 'Recent runs', detail: '12', actionLabel: 'See all', onAction: () {})),
    );
    expect(tester.getSemantics(find.text('Recent runs')), isSemantics(label: 'Recent runs', isHeader: true));
    expect(find.bySemanticsLabel('12'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('See all, Recent runs')),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true, isHeader: false),
    );
    handle.dispose();
  });

  testWidgets('hit area meets the touch target around a smaller pill', (tester) async {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      var taps = 0;
      final theme = AeroThemeData.logbook(platform: platform);
      await tester.pumpWidget(
        harness(
          AeroSectionHeader(title: 'Runs', actionLabel: 'All', onAction: () => taps++),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      final target = tester.getRect(find.byType(AeroPressable));
      final pill = tester.getRect(find.byType(AnimatedContainer));
      expect(target.height, greaterThanOrEqualTo(theme.minTouchTarget));
      expect(target.width, greaterThanOrEqualTo(theme.minTouchTarget));
      expect(pill.height, lessThan(36));
      // Just inside the hit area, outside the pill.
      await tester.tapAt(Offset(target.center.dx, target.top + 2));
      expect(taps, 1);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('keyboard focus rings the pill and Enter and Space activate', (tester) async {
    var taps = 0;
    await tester.pumpWidget(harness(AeroSectionHeader(title: 'Runs', actionLabel: 'See all', onAction: () => taps++)));
    expect(_ring(tester).border, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_ring(tester).border, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(taps, 2);
    await tester.pumpAndSettle();
  });

  testWidgets('without onAction the pill is disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(const AeroSectionHeader(title: 'Runs', actionLabel: 'See all')));
    expect(
      tester.getSemantics(find.bySemanticsLabel('See all, Runs')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    handle.dispose();
  });

  testWidgets('reduced motion: pressing tints the pill without scaling or fading', (tester) async {
    await tester.pumpWidget(
      harness(AeroSectionHeader(title: 'Runs', actionLabel: 'See all', onAction: () {}), systemReduceMotion: true),
    );
    final before = tester.getRect(find.text('See all'));
    final rest = _pill(tester).color;
    final gesture = await tester.startGesture(tester.getCenter(find.text('See all')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration, Duration.zero);
    expect(tester.getRect(find.text('See all')), before);
    expect(_pill(tester).color, isNot(rest));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('mirrors in RTL', (tester) async {
    await tester.pumpWidget(
      harness(
        Directionality(
          textDirection: TextDirection.rtl,
          child: AeroSectionHeader(title: 'Runs', actionLabel: 'See all', onAction: () {}),
        ),
      ),
    );
    final header = tester.getRect(find.byType(AeroSectionHeader));
    expect(tester.getRect(find.byType(AnimatedContainer)).left, closeTo(header.left + 16, 0.01));
    expect(tester.getCenter(find.text('Runs')).dx, greaterThan(tester.getCenter(find.text('See all')).dx));
  });

  testWidgets('long text gives way without overflow at 1.5x', (tester) async {
    Future<void> pump(Widget child) async {
      await tester.pumpWidget(
        harness(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: SizedBox(width: 280, child: child),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }

    const long = 'Everything you read, ran and slept through this month';
    await pump(AeroSectionHeader(title: long, variant: _prominent, actionLabel: 'See all', onAction: () {}));
    bool cut(String text) => tester
        .renderObject<RenderParagraph>(find.descendant(of: find.text(text), matching: find.byType(RichText)))
        .didExceedMaxLines;
    expect(cut('See all'), isFalse);
    expect(cut(long), isTrue);
    await pump(AeroSectionHeader(title: long, detail: long, actionLabel: long, onAction: () {}));
    await pump(const AeroSectionHeader(title: long, detail: long));
  });

  testWidgets('renders in every preset at 390 wide', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const ios = TargetPlatform.iOS;
    for (final (theme, scale) in [
      (AeroThemeData.logbook(platform: ios), 1.0),
      (AeroThemeData.logbook(brightness: Brightness.dark, platform: ios), 1.0),
      (AeroThemeData.native(platform: ios), 1.5),
    ]) {
      await tester.pumpWidget(
        harness(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: _gallery(),
            ),
          ),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
