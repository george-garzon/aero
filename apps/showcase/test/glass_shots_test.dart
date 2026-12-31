// Draws the glass pictures and clips in the docs with the lens on, which a
// browser cannot do. Skipped in normal runs; run tooling/glass_shots.sh.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aero_kit/aero_kit.dart';
import 'package:aero_showcase/demos/demos.dart';
import 'package:aero_showcase/demos/glass_split.dart';
import 'package:aero_showcase/demos/glass_surfaces.dart';
import 'package:aero_showcase/demos/nav_bar_floating.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A height that shrinks the picture to the demo.
const _fit = 700.0;

final _out = Platform.environment['AERO_SHOTS'];

void main() {
  Future<void> save(WidgetTester tester, String name) => tester.runAsync(() async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });

  Future<void> show(WidgetTester tester, Widget child, Size size, double scale) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view
      ..devicePixelRatio = scale
      ..physicalSize = size * scale;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      for (final (family, asset) in [('Inter', 'assets/fonts/Inter.ttf'), ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf')]) {
        await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
      }
      expect(await AeroGlass.precacheLiquid(), isTrue);
    });
    await tester.pumpWidget(AeroApp(
      preset: AeroPreset.minimal(platform: TargetPlatform.iOS).withFont('Inter'),
      themeMode: AeroThemeMode.light,
      home: Center(child: child),
    ));
    // Images decode outside the test's clock.
    await tester.runAsync(() async {
      final context = tester.element(find.byWidget(child));
      for (final photo in ['half-dome', 'moraine-lake', 'coast']) {
        await precacheImage(AssetImage('assets/photos/$photo.webp'), context);
      }
    });
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16)); // Stat counts up.
    }
    if (size.height == _fit) {
      final height = tester.getSize(find.byWidget(child)).height;
      tester.view.physicalSize = Size(size.width, height) * scale;
      await tester.pump();
    }
  }

  Future<void> shoot(WidgetTester tester, String name, Widget child, Size size, {Future<void> Function()? before}) async {
    await show(tester, child, size, 3);
    await before?.call();
    await save(tester, name);
    debugDisableShadows = true;
  }

  /// Records [script] at 30 frames a second into `clips/<name>/`. The frame
  /// with the glass at its clearest is also saved as the still.
  Future<void> film(WidgetTester tester, String name, Widget child, Size size, Future<void> Function(_Film) script) async {
    await show(tester, child, size, 2);
    final film = _Film(tester, name, save);
    await script(film);
    debugDisableShadows = true;
  }

  final skip = _out == null || !ui.ImageFilter.isShaderFilterSupported;

  testWidgets('surfaces', (tester) => shoot(tester, 'surfaces', const GlassSurfacesDemo(), const Size(380, 330)), skip: skip);

  testWidgets(
    'split',
    (tester) => shoot(tester, 'split', const GlassSplitDemo(), const Size(380, 260), before: () async {
      await tester.tap(find.bySemanticsLabel('More actions'));
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }),
    skip: skip,
  );

  testWidgets(
    'lens',
    (tester) => shoot(tester, 'lens', const NavBarFloatingDemo(), const Size(402, 420), before: () async {
      final bar = tester.getRect(find.byType(AeroGlass).last);
      final g = await tester.startGesture(Offset(bar.left + 40, bar.center.dy));
      await g.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await g.moveTo(Offset(bar.left + bar.width * 0.625, bar.center.dy));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }),
    skip: skip,
  );

  // One picture or clip for each component that draws on glass.
  const wide = Size(360, 240);

  testWidgets('switch', skip: skip, (tester) => film(tester, 'switch', demoById('switch-glass')!.builder(_ctx(tester)), const Size(360, _fit), (f) async {
    final row = tester.getRect(find.byType(AeroSwitch).first);
    final on = Offset(row.right - 16, row.center.dy);
    await f.hold(6);
    await f.press(on);
    await f.hold(6);
    await f.drag(on + const Offset(-28, 0), 10);
    f.still();
    await f.drag(on + const Offset(-60, 0), 10);
    await f.hold(4);
    await f.drag(on + const Offset(10, 0), 16);
    await f.hold(4);
    await f.release();
    await f.hold(16);
  }));

  testWidgets('checkbox', skip: skip, (tester) => film(tester, 'checkbox', demoById('checkbox-glass')!.builder(_ctx(tester)), const Size(360, _fit), (f) async {
    final row = tester.getRect(find.byType(AeroCheckbox).last);
    await f.hold(6);
    await f.press(Offset(row.left + 11, row.center.dy));
    await f.hold(14);
    await f.release();
    await f.hold(14);
    await f.press(Offset(row.left + 11, row.center.dy));
    await f.hold(10);
    f.still();
    await f.hold(4);
    await f.cancel();
    await f.hold(14);
  }));

  testWidgets('slider', skip: skip, (tester) => film(tester, 'slider', demoById('slider-glass')!.builder(_ctx(tester)), const Size(360, _fit), (f) async {
    final s = tester.getRect(find.byType(AeroSlider).first);
    final at = Offset(s.left + s.width * 0.6, s.center.dy);
    await f.hold(6);
    await f.press(at);
    await f.drag(at + const Offset(-90, 0), 24);
    await f.hold(4);
    f.still();
    await f.drag(at + const Offset(40, 0), 24);
    await f.hold(4);
    await f.release();
    await f.hold(16);
  }));

  testWidgets('tabs', skip: skip, (tester) => film(tester, 'tabs', const _Photo(photo: 'coast', child: _Tabs()), const Size(360, 170), (f) async {
    final t = tester.getRect(find.byType(AeroTabs<String>));
    final at = Offset(t.left + t.width / 6, t.center.dy);
    await f.hold(6);
    await f.press(at);
    await f.hold(4);
    await f.drag(at + Offset(t.width / 3 * 0.8, 0), 18);
    f.still();
    await f.drag(at + Offset(t.width / 3 * 2, 0), 18);
    await f.hold(4);
    await f.release();
    await f.hold(16);
  }));

  testWidgets('button', skip: skip, (tester) => film(tester, 'button', const _Photo(photo: 'moraine-lake', child: _Buttons()), const Size(360, 200), (f) async {
    final at = tester.getCenter(find.byType(AeroButton));
    await f.hold(6);
    await f.press(at);
    await f.hold(4);
    await f.drag(at + const Offset(60, -34), 14);
    await f.hold(3);
    f.still();
    await f.drag(at + const Offset(-50, 26), 18);
    await f.cancel();
    await f.hold(20);
  }));

  testWidgets('nav-bar', skip: skip, (tester) => film(tester, 'nav-bar', const NavBarFloatingDemo(), const Size(402, 300), (f) async {
    final bar = tester.getRect(find.byType(AeroGlass).last);
    final at = Offset(bar.left + 44, bar.center.dy);
    await f.hold(6);
    await f.press(at);
    await f.drag(Offset(bar.left + bar.width * 0.625, bar.center.dy), 26);
    await f.hold(4);
    f.still();
    await f.drag(Offset(bar.left + bar.width * 0.375, bar.center.dy), 20);
    await f.hold(4);
    await f.release();
    await f.hold(18);
  }));

  for (final name in [
    'chips', 'stepper', 'toggle-group', 'stat',
  ]) {
    testWidgets(name, skip: skip, (tester) => shoot(tester, name, demoById('$name-glass')!.builder(_ctx(tester)), const Size(360, _fit)));
  }

  for (final (name, child, size) in <(String, Widget, Size)>[
    ('card', const _Photo(child: _Card()), wide),
    (
      'accordion',
      const _Photo(child: AeroExpandableCard(
        variant: AeroCardVariant.glass,
        initiallyExpanded: true,
        header: AeroText('Lisbon → Kyoto', className: 'text-lg font-semibold'),
        child: AeroText('Terminal 1, gate B12. Boarding starts at 18:40.', className: 'text-sm opacity-80'),
      )),
      wide,
    ),
    ('badge', const _Photo(photo: 'coast', child: _Badges()), const Size(360, 150)),
    ('input', const _Photo(child: AeroInput.search(variant: AeroInputVariant.glass, placeholder: 'Search flights')), const Size(360, 170)),
  ]) {
    testWidgets(name, skip: skip, (tester) => shoot(tester, name, child, size));
  }

  // Surfaces that open over the page.
  for (final (name, size, open) in <(String, Size, void Function(BuildContext))>[
    ('menu', const Size(360, 330), (c) => showAeroMenu<String>(context: c, items: _menu)),
    ('popover', const Size(360, 300), (c) => showAeroPopover<void>(context: c, builder: (_) => const _Fare())),
    ('dialog', const Size(360, 420), (c) => showAeroDialog<bool>(
      context: c,
      title: 'Cancel this trip?',
      message: 'Your seats go back on sale.',
      actions: const [AeroDialogAction('Keep trip'), AeroDialogAction('Cancel trip', value: true, variant: AeroButtonVariant.destructive)],
    )),
    ('action-sheet', const Size(360, 480), (c) => showAeroActionSheet<String>(
      context: c,
      title: 'Share itinerary',
      actions: const [AeroDialogAction('Copy link', value: 'copy'), AeroDialogAction('Send by email', value: 'mail')],
      cancel: const AeroDialogAction('Cancel'),
    )),
    ('bottom-sheet', const Size(360, 480), (c) => showAeroSheet<void>(
      context: c,
      glass: true,
      builder: (_) => const Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, 28), child: _Fare()),
    )),
    ('select', const Size(360, 480), (c) {}),
    ('toast', const Size(360, 240), (c) => showAeroToast(c, 'Seat 14A saved', icon: const Icon(Icons.check_circle_rounded), tone: AeroToastTone.success, description: 'Window, row 14.')),
  ]) {
    testWidgets(name, skip: skip, (tester) => shoot(tester, name, _Photo(child: name == 'select' ? demoById('select-glass')!.builder(_ctx(tester)) : _Open(open, y: name == 'toast' ? 0.8 : -0.8)), size, before: () async {
      await tester.tap(name == 'select' ? find.byType(AeroSelect<String>) : find.byType(AeroButton));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }));
  }

  testWidgets('scaffold', skip: skip, (tester) => shoot(tester, 'scaffold', const _Page(), const Size(360, 480), before: () async {
    final g = await tester.startGesture(const Offset(180, 300));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, -6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
  }));

  testWidgets('context-menu', skip: skip, (tester) => shoot(tester, 'context-menu', const _Photo(child: AeroContextMenu<String>(items: _menu, child: _Card())), const Size(360, 420), before: () async {
    await tester.longPress(find.byType(_Card));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }));

  testWidgets('tooltip', skip: skip, (tester) => shoot(tester, 'tooltip', _Photo(child: Align(
    alignment: const Alignment(0, 0.6),
    child: AeroTooltip(
      message: 'Share trip',
      glass: true,
      child: AeroIconButton(icon: const Icon(Icons.ios_share_rounded), semanticLabel: 'Share', variant: AeroButtonVariant.glass, onPressed: () {}),
    ),
  )), const Size(360, 200), before: () async {
    final g = await tester.startGesture(tester.getCenter(find.byType(AeroIconButton)));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));
    addTearDown(g.up);
  }));

  testWidgets('toolbar', skip: skip, (tester) => shoot(tester, 'toolbar', _Photo(child: Align(
    alignment: Alignment.bottomCenter,
    child: AeroToolbar(semanticLabel: 'Session', safeArea: false, actions: [
      AeroToolbarAction(icon: const Icon(Icons.swap_vert_rounded), label: 'Reverse', onPressed: () {}),
      AeroToolbarAction(icon: const Icon(Icons.pause_rounded), label: 'Pause', onPressed: () {}),
      AeroToolbarAction(icon: const Icon(Icons.add_rounded), label: 'Add', onPressed: () {}),
    ]),
  )), const Size(360, 200)));

  testWidgets('session-bar', skip: skip, (tester) async {
    final session = AeroSessionController(initial: const Duration(minutes: 18, seconds: 41), running: false);
    addTearDown(session.dispose);
    await shoot(tester, 'session-bar', _Photo(child: AeroSessionBar(
      title: 'Evening reading',
      leading: const Icon(Icons.menu_book_rounded),
      controller: session,
      onPressed: () {},
      onDiscard: () {},
    )), const Size(360, 170));
  });

  testWidgets('carousel', skip: skip, (tester) => shoot(
    tester, 'carousel', const _Photo(child: Align(alignment: Alignment.bottomCenter, child: AeroPageDots(count: 5, index: 1, glass: true))), const Size(360, 200)));

  testWidgets('refresh', skip: skip, (tester) => shoot(tester, 'refresh', _Photo(child: AeroRefresh(
    onRefresh: () async {},
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      children: const [_Card(), SizedBox(height: 12), _Card()],
    ),
  )), const Size(360, 300), before: () async {
    final g = await tester.startGesture(const Offset(180, 80));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 400));
    addTearDown(g.up);
  }));

  testWidgets('top-bar', skip: skip, (tester) => shoot(tester, 'top-bar', demoById('top-bar-large')!.builder(_ctx(tester)), const Size(402, 300), before: () async {
    final g = await tester.startGesture(const Offset(200, 210));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, -13));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 400));
    addTearDown(g.up);
  }));
}

BuildContext _ctx(WidgetTester tester) => _Never();

/// The demo builders ignore their context.
class _Never extends Fake implements BuildContext {}

class _Film {
  _Film(this.tester, this.name, this.save);
  final WidgetTester tester;
  final String name;
  final Future<void> Function(WidgetTester, String) save;
  late TestGesture _finger;
  Offset _at = Offset.zero;
  int _n = 0;

  Future<void> _frame() async {
    await tester.pump(const Duration(milliseconds: 17));
    await tester.pump(const Duration(milliseconds: 16));
    await save(tester, 'clips/$name/${(_n++).toString().padLeft(3, '0')}');
  }

  Future<void> hold(int frames) async {
    for (var i = 0; i < frames; i++) {
      await _frame();
    }
  }

  Future<void> press(Offset at) async {
    _finger = await tester.startGesture(_at = at);
    await _frame();
  }

  Future<void> drag(Offset to, int frames) async {
    final from = _at;
    for (var i = 1; i <= frames; i++) {
      await _finger.moveTo(_at = Offset.lerp(from, to, Curves.easeInOut.transform(i / frames))!);
      await _frame();
    }
  }

  Future<void> release() => _finger.up();
  Future<void> cancel() => _finger.cancel();

  /// Marks the last frame as the picture shown before the clip plays.
  void still() => File('$_out/clips/$name/still.txt').writeAsStringSync('${_n - 1}'.padLeft(3, '0'));
}

class _Photo extends StatelessWidget {
  const _Photo({required this.child, this.photo = 'half-dome'});
  final String photo;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: DecoratedBox(
      decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/photos/$photo.webp'), fit: BoxFit.cover)),
      child: Padding(padding: const EdgeInsets.all(24), child: Center(child: child)),
    ),
  );
}

class _Open extends StatelessWidget {
  const _Open(this.open, {this.y = -0.8});
  final double y;
  final void Function(BuildContext) open;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment(0, y),
    child: Builder(builder: (c) => AeroButton('Open', variant: AeroButtonVariant.glass, onPressed: () => open(c))),
  );
}

const _menu = <AeroMenuEntry<String>>[
  AeroMenuItem(label: 'Pin to top', value: 'pin', icon: Icon(Icons.push_pin_outlined)),
  AeroMenuItem(label: 'Share', value: 'share', icon: Icon(Icons.ios_share_rounded)),
  AeroMenuDivider(),
  AeroMenuItem(label: 'Delete', value: 'delete', destructive: true, icon: Icon(Icons.delete_outline_rounded)),
];

class _Tabs extends StatefulWidget {
  const _Tabs();

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  String tab = 'map';

  @override
  Widget build(BuildContext context) => AeroTabs<String>(
    glass: true,
    value: tab,
    onChanged: (v) => setState(() => tab = v),
    tabs: const [
      AeroTab(value: 'map', label: 'Map'),
      AeroTab(value: 'transit', label: 'Transit'),
      AeroTab(value: 'saved', label: 'Saved'),
    ],
  );
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 12,
    children: [
      AeroButton('Directions', variant: AeroButtonVariant.glass, onPressed: () {}),
      AeroIconButton(icon: const Icon(Icons.favorite_border_rounded), semanticLabel: 'Save', variant: AeroButtonVariant.glass, onPressed: () {}),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) => const AeroCard(
    variant: AeroCardVariant.glass,
    child: AeroBox(className: 'gap-1 w-full', children: [
      AeroText('Lisbon → Kyoto', className: 'text-lg font-semibold'),
      AeroText('Gate B12 · Boarding 18:40', className: 'text-sm opacity-80'),
    ]),
  );
}

class _Badges extends StatelessWidget {
  const _Badges();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 10,
    children: [
      AeroBadge('Live', variant: AeroBadgeVariant.glass, icon: Icon(Icons.circle, size: 8)),
      AeroBadge('Gate B12', variant: AeroBadgeVariant.glass),
      AeroBadge('24°', variant: AeroBadgeVariant.glass),
    ],
  );
}

/// Coloured rows under a top bar and a navigation bar.
class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => AeroScaffold(
    topBar: const AeroTopBar(title: 'Trips'),
    navBar: AeroNavBar<int>(
      value: 0,
      onChanged: (_) {},
      semanticLabel: 'Main',
      items: const [
        AeroNavItem(value: 0, icon: Icon(Icons.luggage), label: 'Trips'),
        AeroNavItem(value: 1, icon: Icon(Icons.favorite_border), label: 'Saved'),
        AeroNavItem(value: 2, icon: Icon(Icons.person_outline), label: 'Profile'),
      ],
    ),
    body: ListView(children: [
      for (final (name, photo) in [('Moraine Lake', 'moraine-lake'), ('Palm Coast', 'coast'), ('Half Dome', 'half-dome'), ('Lake shore', 'moraine-lake'), ('The shallows', 'coast'), ('Yosemite', 'half-dome')])
        Container(
          height: 110,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(16),
          alignment: Alignment.bottomLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            image: DecorationImage(image: AssetImage('assets/photos/$photo.webp'), fit: BoxFit.cover),
          ),
          child: AeroText(name, className: 'text-xl font-bold text-white'),
        ),
    ]),
  );
}

class _Fare extends StatelessWidget {
  const _Fare();

  @override
  Widget build(BuildContext context) => const AeroBox(className: 'gap-1', children: [
    AeroText('Lisbon to Tokyo', className: 'text-lg font-semibold'),
    AeroText('Fare €612 · Taxes €72', className: 'text-sm opacity-80'),
  ]);
}
