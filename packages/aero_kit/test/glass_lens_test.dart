// The lens itself. The drawing tests need Impeller:
//   flutter test --enable-impeller test/glass_lens_test.dart
// Under the default test renderer they are skipped and only behaviour is checked.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

final _noLens = !ui.ImageFilter.isShaderFilterSupported;

/// Vertical stripes, 20 px wide.
class _Stripes extends CustomPainter {
  const _Stripes();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    for (var x = 0.0; x < size.width; x += 40) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 20, size.height), Paint()..color = const Color(0xFF000000));
    }
  }

  @override
  bool shouldRepaint(_Stripes old) => false;
}

class _Pixels {
  _Pixels(this.data, this.width);
  final ByteData data;
  final int width;
  double light(double x, double y) {
    final o = (y.floor() * width + x.floor()) * 4;
    return (0.2126 * data.getUint8(o) + 0.7152 * data.getUint8(o + 1) + 0.0722 * data.getUint8(o + 2)) / 255;
  }
}

Future<_Pixels> _shoot(WidgetTester tester) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    return _Pixels((await image.toByteData())!, image.width);
  }))!;
}

Future<void> _scene(WidgetTester tester, List<Widget> children, {Brightness brightness = Brightness.light}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(400, 300);
  addTearDown(tester.view.reset);
  expect(await tester.runAsync(AeroGlass.precacheLiquid), isTrue);
  await tester.pumpWidget(AeroApp(
    theme: AeroThemeData.minimal(brightness: brightness, platform: TargetPlatform.iOS),
    home: Stack(children: [const Positioned.fill(child: CustomPaint(painter: _Stripes())), ...children]),
  ));
  await tester.pumpAndSettle(); // a theme change fades in
}

Widget _glass(double width, double height, {AeroGlassMaterial material = AeroGlassMaterial.regular}) => SizedBox(
      width: width,
      height: height,
      child: AeroGlass(material: material, borderRadius: BorderRadius.circular(height / 2), shadow: false),
    );

void main() {
  group('drawing', () {
    testWidgets('the backdrop folds at the rim and is straight in the middle', (tester) async {
      await _scene(tester, [Positioned(left: 50, top: 80, child: _glass(300, 120, material: AeroGlassMaterial.clear))]);
      final p = await _shoot(tester);
      // Middle: stripes stay where they are (black 160…180, white 180…200).
      expect(p.light(170, 140), lessThan(0.3));
      expect(p.light(190, 140), greaterThan(0.8));
      // Left edge at mid height: black on the page, and here shows the white
      // stripe that lies further inside.
      final fold = [for (var x = 51.0; x < 56; x++) p.light(x, 140)];
      final page = [for (var x = 51.0; x < 56; x++) p.light(x, 20)];
      expect(page.every((v) => v < 0.05), isTrue);
      expect(fold.reduce((a, b) => a > b ? a : b), greaterThan(0.4));
    }, skip: _noLens);

    testWidgets('the face keeps text readable over black and over white', (tester) async {
      for (final b in Brightness.values) {
        await _scene(tester, [Positioned(left: 20, top: 60, child: _glass(360, 180))], brightness: b);
        final p = await _shoot(tester);
        final row = [for (var x = 80.0; x < 320; x++) p.light(x, 150)];
        // 4.5:1 against near-black text needs about 0.47; against white, at most 0.47.
        if (b == Brightness.light) {
          expect(row.reduce((a, b) => a < b ? a : b), greaterThan(0.5));
        } else {
          expect(row.reduce((a, b) => a > b ? a : b), lessThan(0.47));
        }
      }
    }, skip: _noLens);

    testWidgets('follows a move that does not repaint it', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await _scene(tester, [
        ListView(controller: controller, children: [
          const SizedBox(height: 100),
          Center(child: RepaintBoundary(child: _glass(200, 80))),
          const SizedBox(height: 600),
        ]),
      ]);
      controller.jumpTo(60);
      await tester.pump();
      final p = await _shoot(tester);
      // The glass is at y 40…120 now: evened out there (its face spans less than
      // half the range), the bare page below.
      expect((p.light(170, 80) - p.light(190, 80)).abs(), lessThan(0.47));
      expect((p.light(170, 180) - p.light(190, 180)).abs(), greaterThan(0.9));
    }, skip: _noLens);

    testWidgets('surfaces in a merging group join; without merge they do not', (tester) async {
      Widget pair(double merge) => Positioned(
            left: 102,
            top: 100,
            child: AeroGlassGroup(merge: merge, child: Row(children: [_glass(80, 80), const SizedBox(width: 8), _glass(80, 80)])),
          );
      // In the gap, at mid height, over a white stripe (180…200).
      await _scene(tester, [pair(0)], brightness: Brightness.dark);
      expect((await _shoot(tester)).light(186, 140), greaterThan(0.9));
      await _scene(tester, [pair(40)], brightness: Brightness.dark);
      expect((await _shoot(tester)).light(186, 140), lessThan(0.6));
    }, skip: _noLens);

    testWidgets('a square side on the edge of the screen has no rim', (tester) async {
      const bar = SizedBox(height: 80, child: AeroGlass(shadow: false));
      Future<List<double>> left(double inset) async {
        await _scene(tester, [
          const Positioned.fill(child: ColoredBox(color: Color(0xFF808080))),
          Positioned(left: inset, right: 0, top: 0, child: bar),
        ]);
        final p = await _shoot(tester);
        return [for (var x = 0; x < 12; x++) p.light(inset + x, 40)];
      }

      double spread(List<double> v) => v.reduce((a, b) => a > b ? a : b) - v.reduce((a, b) => a < b ? a : b);
      expect(spread(await left(0)), lessThan(0.01));
      expect(spread(await left(40)), greaterThan(0.03));
    }, skip: _noLens);

    testWidgets('a soft edge starts without a line and hides detail at the edge', (tester) async {
      await _scene(tester, [
        const Positioned(left: 0, right: 0, top: 0, height: 120, child: AeroSoftEdge(edge: AxisDirection.up, wash: 0)),
      ]);
      final p = await _shoot(tester);
      double contrast(double y) => p.light(190, y) - p.light(170, y);
      expect(contrast(200), greaterThan(0.95));
      expect(contrast(118), greaterThan(0.9)); // Just inside: still sharp.
      expect(contrast(4), lessThan(0.6));
      for (var y = 5.0; y < 130; y++) {
        expect((contrast(y) - contrast(y - 1)).abs(), lessThan(0.06), reason: 'step at $y');
      }
    }, skip: _noLens);

    testWidgets('a fading surface is frosted, not black', (tester) async {
      await _scene(tester, [
        Positioned(
          left: 60,
          top: 60,
          child: Opacity(opacity: 0.9, child: Column(children: [_glass(200, 60), ColoredBox(color: const Color(0xFFFFFFFF), child: _glass(200, 60))])),
        ),
      ]);
      expect((await _shoot(tester)).light(150, 90), greaterThan(0.4));
    }, skip: _noLens);
  });

  group('AeroGlassTouch', () {
    Widget touch({bool enabled = true, bool reduce = false}) => harness(
          AeroGlassTouch(enabled: enabled, child: const SizedBox(width: 100, height: 50, child: AeroGlass())),
          systemReduceMotion: reduce,
        );
    Rect rect(WidgetTester tester) => tester.getRect(find.byType(AeroGlass));

    testWidgets('stretches toward the finger and springs back', (tester) async {
      await tester.pumpWidget(touch());
      final rest = rect(tester);
      final g = await tester.startGesture(rest.center);
      await g.moveBy(const Offset(60, 0));
      await tester.pump();
      final pulled = rect(tester);
      expect(pulled.width, greaterThan(rest.width));
      expect(pulled.height, lessThan(rest.height));
      expect(pulled.right, greaterThan(rest.right));
      await g.up();
      await tester.pumpAndSettle();
      expect(rect(tester).width, closeTo(rest.width, 0.1));
    });

    testWidgets('a grab mid-spring carries on from there', (tester) async {
      await tester.pumpWidget(touch());
      final center = rect(tester).center;
      var g = await tester.startGesture(center);
      await g.moveBy(const Offset(80, 0));
      await tester.pump();
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      final before = rect(tester).width;
      g = await tester.startGesture(center);
      await g.moveBy(const Offset(0.01, 0));
      await tester.pump();
      expect(rect(tester).width, closeTo(before, 0.5));
      await g.up();
      await tester.pumpAndSettle();
    });

    testWidgets('stays still under reduced motion and when disabled', (tester) async {
      for (final w in [touch(reduce: true), touch(enabled: false)]) {
        await tester.pumpWidget(w);
        final rest = rect(tester);
        final g = await tester.startGesture(rest.center);
        await g.moveBy(const Offset(60, 0));
        await tester.pump();
        expect(rect(tester), rest);
        await g.up();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('taps still reach what is inside', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(AeroButton('Share', variant: AeroButtonVariant.glass, onPressed: () => taps++)));
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });

  group('AeroNavBar lens', () {
    Widget bar(ValueChanged<int>? onChanged, {int value = 0, bool reduce = false, AeroNavBarStyle style = AeroNavBarStyle.floating}) => harness(
          SizedBox(
            width: 360,
            child: AeroNavBar<int>(
              value: value,
              onChanged: onChanged,
              style: style,
              items: const [
                AeroNavItem(value: 0, icon: SizedBox.square(dimension: 24), label: 'Home'),
                AeroNavItem(value: 1, icon: SizedBox.square(dimension: 24), label: 'Trips'),
                AeroNavItem(value: 2, icon: SizedBox.square(dimension: 24), label: 'Profile'),
              ],
            ),
          ),
          systemReduceMotion: reduce,
        );
    Iterable<AeroGlassMaterial> materials(WidgetTester tester) => tester.widgetList<AeroGlass>(find.byType(AeroGlass)).map((g) => g.material);

    testWidgets('a drag lifts a clear lens and picks the item it lands on', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(bar(picked.add));
      expect(materials(tester), isNot(contains(AeroGlassMaterial.clear)));
      final g = await tester.startGesture(tester.getCenter(find.text('Home')));
      await g.moveBy(const Offset(30, 0));
      await tester.pump();
      await g.moveTo(tester.getCenter(find.text('Profile')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(materials(tester), contains(AeroGlassMaterial.clear));
      expect(picked, isEmpty);
      await g.up();
      await tester.pumpAndSettle();
      expect(picked, [2]);
      expect(materials(tester), isNot(contains(AeroGlassMaterial.clear)));
    });

    testWidgets('reduced motion: the drag works without the lens', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(bar(picked.add, reduce: true));
      final g = await tester.startGesture(tester.getCenter(find.text('Home')));
      await g.moveBy(const Offset(30, 0));
      await g.moveTo(tester.getCenter(find.text('Trips')));
      await tester.pump();
      expect(materials(tester), isNot(contains(AeroGlassMaterial.clear)));
      await g.up();
      await tester.pumpAndSettle();
      expect(picked, [1]);
    });

    testWidgets('a docked bar does not drag', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(bar(picked.add, style: AeroNavBarStyle.docked));
      await tester.drag(find.text('Home'), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
    });
  });

  test('glass-clear parses, and clear glass blurs least', () {
    expect(AeroStyle.parse('glass-clear').glass, AeroGlassMaterial.clear);
    expect(AeroGlassMaterial.clear.blur, lessThan(AeroGlassMaterial.thin.blur));
  });
}
