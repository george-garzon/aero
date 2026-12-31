import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A clock the test moves by hand.
class _Clock {
  DateTime time = DateTime(2026, 5, 4, 20);
  DateTime now() => time;
  void add(Duration d) => time = time.add(d);
}

const _start = Duration(minutes: 18, seconds: 41);

class _PaintCounter extends CustomPainter {
  _PaintCounter(this.onPaint);
  final VoidCallback onPaint;
  @override
  void paint(Canvas canvas, Size size) => onPaint();
  @override
  bool shouldRepaint(_PaintCounter old) => false;
}

void main() {
  late _Clock clock;
  setUp(() => clock = _Clock());

  AeroSessionController session({Duration initial = _start, bool running = true}) {
    final c = AeroSessionController(initial: initial, running: running, now: clock.now);
    addTearDown(c.dispose);
    return c;
  }

  Future<void> tick(WidgetTester tester, [Duration d = const Duration(seconds: 1)]) async {
    clock.add(d);
    await tester.pump(d);
  }

  Widget bar(AeroSessionController c, {VoidCallback? onPressed, VoidCallback? onDiscard, String? semanticLabel, Widget? leading}) =>
      SizedBox(
        width: 360,
        child: AeroSessionBar(
          title: 'Evening reading',
          controller: c,
          leading: leading,
          onPressed: onPressed,
          onDiscard: onDiscard,
          semanticLabel: semanticLabel,
        ),
      );

  Finder button(String label) =>
      find.byWidgetPredicate((w) => w is AeroPressable && w.semanticLabel == label);

  group('AeroSessionController', () {
    test('counts running time only and notifies on changes', () {
      final c = session(initial: Duration.zero);
      var calls = 0;
      c.addListener(() => calls++);
      clock.add(const Duration(seconds: 10));
      expect(c.elapsed, const Duration(seconds: 10));
      c.pause();
      c.pause();
      clock.add(const Duration(hours: 1));
      expect(c.elapsed, const Duration(seconds: 10));
      expect(c.isRunning, isFalse);
      c.toggle();
      c.start();
      clock.add(const Duration(seconds: 5));
      expect(c.elapsed, const Duration(seconds: 15));
      expect(calls, 2);
      c.reset();
      expect(c.elapsed, Duration.zero);
      expect(c.isRunning, isTrue);
      expect(calls, 3);
    });

    test('starts paused when asked, and survives a clock set backwards', () {
      final c = session(running: false);
      clock.add(const Duration(minutes: 1));
      expect(c.elapsed, _start);
      c.start();
      clock.add(const Duration(minutes: -5));
      expect(c.elapsed, _start);
    });
  });

  test('formats m:ss, then h:mm:ss past an hour', () {
    expect(AeroSessionTime.format(const Duration(seconds: 5)), '0:05');
    expect(AeroSessionTime.format(_start), '18:41');
    expect(AeroSessionTime.format(const Duration(hours: 1, minutes: 4, seconds: 9)), '1:04:09');
    expect(AeroSessionTime.format(const Duration(hours: 26)), '26:00:00');
  });

  testWidgets('ticks each second, stops while paused, catches up after a gap', (tester) async {
    final c = session(initial: const Duration(seconds: 1, milliseconds: 600));
    await tester.pumpWidget(harness(bar(c)));
    expect(find.text('0:01'), findsOneWidget);
    // Lands on the second, not a full second after it was built.
    await tick(tester, const Duration(milliseconds: 400));
    expect(find.text('0:02'), findsOneWidget);
    await tick(tester);
    expect(find.text('0:03'), findsOneWidget);

    c.pause();
    await tester.pump();
    await tick(tester, const Duration(seconds: 30));
    expect(find.text('0:03'), findsOneWidget);

    c.start();
    // The app slept for two hours: only the clock moved.
    clock.add(const Duration(hours: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2:00:03'), findsOneWidget);
  });

  testWidgets('no timer while hidden; right again when shown', (tester) async {
    final c = session();
    Widget page(bool on) => harness(TickerMode(enabled: on, child: bar(c)));
    await tester.pumpWidget(page(false));
    await tick(tester, const Duration(seconds: 9));
    expect(find.text('18:41'), findsOneWidget);
    await tester.pumpWidget(page(true));
    expect(find.text('18:50'), findsOneWidget);
  });

  testWidgets('follows a new controller and lets go of the old one', (tester) async {
    final a = session();
    final b = session(initial: const Duration(minutes: 2));
    await tester.pumpWidget(harness(AeroSessionTime(controller: a)));
    await tester.pumpWidget(harness(AeroSessionTime(controller: b)));
    expect(find.text('2:00'), findsOneWidget);
    // ignore: invalid_use_of_protected_member
    expect(a.hasListeners, isFalse);
    await tester.pumpWidget(const SizedBox());
    // ignore: invalid_use_of_protected_member
    expect(b.hasListeners, isFalse);
  });

  testWidgets('a tick repaints the text alone and keeps its width', (tester) async {
    var paints = 0;
    final c = session();
    await tester.pumpWidget(harness(bar(
      c,
      leading: CustomPaint(size: const Size.square(30), painter: _PaintCounter(() => paints++)),
    )));
    final width = tester.getSize(find.byType(AeroSessionTime)).width;
    final before = paints;
    expect(before, greaterThan(0));
    await tick(tester);
    expect(find.text('18:42'), findsOneWidget);
    expect(paints, before);
    expect(tester.getSize(find.byType(AeroSessionTime)).width, width);
  });

  testWidgets('body, pause and discard are separate targets of full size', (tester) async {
    final log = <String>[];
    final c = session();
    await tester.pumpWidget(harness(bar(c, onPressed: () => log.add('open'), onDiscard: () => log.add('discard'))));
    expect(tester.getSize(find.byType(AeroSessionBar)).height, AeroSessionBar.barHeight);

    await tester.tap(find.text('Evening reading'));
    await tester.tap(find.text('18:41'));
    expect(log, ['open', 'open']);
    await tester.tap(button('Pause'));
    await tester.pumpAndSettle();
    expect(c.isRunning, isFalse);
    expect(log, ['open', 'open']);
    await tester.tap(button('Discard session'));
    await tester.pumpAndSettle();
    expect(log, ['open', 'open', 'discard']);

    final pause = tester.getRect(button('Resume'));
    final discard = tester.getRect(button('Discard session'));
    for (final r in [pause, discard]) {
      expect(r.width, greaterThanOrEqualTo(44));
      expect(r.height, greaterThanOrEqualTo(44));
    }
    expect(pause.overlaps(discard), isFalse);
  });

  testWidgets('targets are 48 wide on Android', (tester) async {
    await tester.pumpWidget(harness(
      bar(session(), onDiscard: () {}),
      theme: AeroThemeData.logbook(platform: TargetPlatform.android),
    ));
    expect(tester.getSize(button('Pause')).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(button('Discard session')).width, greaterThanOrEqualTo(48));
  });

  testWidgets('keyboard reaches and activates each part, with a visible ring', (tester) async {
    final log = <String>[];
    final c = session();
    await tester.pumpWidget(harness(bar(c, onPressed: () => log.add('open'), onDiscard: () => log.add('discard'))));
    final accent = AeroThemeData.minimal(platform: TargetPlatform.iOS).colors.accent;
    final ring = find.byWidgetPredicate((w) {
      final d = w is DecoratedBox ? w.decoration : null;
      return d is BoxDecoration && d.border is Border && (d.border! as Border).top.color == accent;
    });
    expect(ring, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ring, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(log, ['open', 'discard']);
    expect(c.isRunning, isFalse);
    expect(ring, findsOneWidget);
  });

  testWidgets('screen readers get the current time on request, never as a live region', (tester) async {
    final handle = tester.ensureSemantics();
    final c = session();
    await tester.pumpWidget(harness(bar(c, onPressed: () {}, onDiscard: () {}, semanticLabel: 'Open evening reading')));
    SemanticsNode body() => tester.getSemantics(find.text('Evening reading'));
    expect(body().label, 'Open evening reading\n18 minutes 41 seconds');
    expect(body().flagsCollection.isButton, isTrue);
    expect(body().flagsCollection.isLiveRegion, isFalse);
    await tick(tester);
    expect(body().label, 'Open evening reading\n18 minutes 42 seconds');
    c.pause();
    await tester.pumpAndSettle();
    expect(body().label, endsWith('42 seconds, paused'));
    expect(find.bySemanticsLabel('Resume'), findsOneWidget);
    expect(find.bySemanticsLabel('Discard session'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('without callbacks: no discard, and the body is not a button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(bar(session())));
    expect(button('Discard session'), findsNothing);
    expect(tester.getSemantics(find.text('Evening reading')).flagsCollection.isButton, isFalse);
    handle.dispose();
  });

  testWidgets('the pause glyph springs, can be interrupted, and jumps under reduced motion', (tester) async {
    final c = session();
    await tester.pumpWidget(harness(bar(c)));
    c.pause();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.hasRunningAnimations, isTrue);
    c.start();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(harness(bar(c), systemReduceMotion: true));
    await tester.pumpAndSettle();
    c.pause();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('mirrors in RTL and keeps the time left to right', (tester) async {
    await tester.pumpWidget(harness(Directionality(
      textDirection: TextDirection.rtl,
      child: bar(session(), onDiscard: () {}),
    )));
    expect(tester.getCenter(button('Pause')).dx, lessThan(tester.getCenter(find.text('18:41')).dx));
    expect(tester.getCenter(button('Discard session')).dx, lessThan(tester.getCenter(button('Pause')).dx));
    expect(tester.widget<Text>(find.text('18:41')).textDirection, TextDirection.ltr);
  });

  for (final (name, theme, scale) in [
    ('logbook light', AeroThemeData.logbook(platform: TargetPlatform.iOS), 1.0),
    ('logbook dark', AeroThemeData.logbook(brightness: Brightness.dark, platform: TargetPlatform.iOS), 1.0),
    ('native at 1.5× text', AeroThemeData.native(platform: TargetPlatform.android), 1.5),
  ]) {
    testWidgets('renders in $name', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = session(initial: const Duration(hours: 11, minutes: 4));
      await tester.pumpWidget(harness(
        MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AeroSessionTime(controller: c, className: 'text-3xl font-bold text-accent'),
            Padding(
              padding: const EdgeInsets.all(16),
              child: AeroSessionBar(
                title: 'A long evening of reading by the window',
                controller: c,
                leading: const AeroBox(className: 'bg-accent/10 w-[30px] h-[30px]'),
                onPressed: () {},
                onDiscard: () {},
              ),
            ),
          ]),
        ),
        theme: theme,
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('11:04:00'), findsNWidgets(2));
    });
  }

}
