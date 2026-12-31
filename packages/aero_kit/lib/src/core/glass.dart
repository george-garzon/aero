// Aero glass: a translucent material modelled on iOS liquid glass.
//
// Two renderers share one look. `AeroGlassQuality.liquid` runs a fragment
// shader (aero_glass.frag) over the backdrop: it folds at the rim, and
// neighbouring surfaces can merge. `AeroGlassQuality.full` is plain Flutter,
// with the same blur, tone and rim but no bending, and it is what draws where
// neither route to the lens works.
//
// The lens reaches the backdrop in one of two ways. Impeller runs the shader as
// a backdrop filter. Flutter web cannot, so there the surface composes what was
// painted before it into a small image and runs the same shader over that.
//
// Not Apple's Liquid Glass, and it uses no Apple API. The look, the press and
// the merging are modelled on liquid_glass_widgets (Copyright (c) 2024-2026
// Sebastian Degenaar, MIT), which grew out of liquid_glass_renderer (Copyright
// 2025 Tim Lehmann for whynotmake.it). The code here is Aero's own.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'style.dart';
import 'theme.dart';
import 'tokens.dart';

/// The glass quality to render with here: the theme's setting, dropped to
/// [AeroGlassQuality.solid] when the system asks for higher contrast.
AeroGlassQuality aeroGlassQuality(BuildContext context) {
  if (MediaQuery.maybeHighContrastOf(context) ?? false) return AeroGlassQuality.solid;
  return AeroTheme.of(context).glassQuality;
}

/// Lets the glass surfaces below it share one backdrop capture instead of
/// each sampling the screen on its own, which is cheaper on phones.
///
/// Wrap surfaces that sit side by side and do not overlap, such as a bottom
/// navigation bar and a floating button. Do not put it around a surface that
/// must blur another glass surface: grouped surfaces all see the backdrop as
/// it was before the first of them painted.
///
/// With [merge] set, surfaces that come near each other also flow together like
/// drops of water:
///
/// ```dart
/// AeroGlassGroup(
///   merge: 24,
///   child: Row(children: [backButton, titlePill]),
/// )
/// ```
///
/// Merging needs [AeroGlassQuality.liquid]; elsewhere the surfaces stay apart.
/// Up to eight surfaces join, they share the first one's material, and a
/// surface with its own `tint` stays separate on top.
class AeroGlassGroup extends StatefulWidget {
  const AeroGlassGroup({super.key, required this.child, this.merge = 0});

  final Widget child;

  /// How near, in logical pixels, two edges must be to start joining. 0 keeps
  /// surfaces apart.
  final double merge;

  @override
  State<AeroGlassGroup> createState() => _AeroGlassGroupState();
}

class _AeroGlassGroupState extends State<AeroGlassGroup> {
  final _join = _Join();

  @override
  Widget build(BuildContext context) => BackdropGroup(
    child: _JoinScope(
      join: widget.merge > 0 ? _join : null,
      child: _JoinLens(join: _join, merge: widget.merge, child: widget.child),
    ),
  );
}

/// A surface of glass: blurs and evens out whatever is behind it, bends it at
/// the rim where the device can, and lights its edge.
///
/// ```dart
/// AeroGlass(
///   borderRadius: BorderRadius.circular(24),
///   padding: const EdgeInsets.all(16),
///   child: const AeroText('Gate B12 · Boarding 18:40'),
/// )
/// ```
///
/// Text on glass uses the theme's foreground, or the matching `on` color for
/// a [tint] of `accent` or `destructive`. Inside an [AeroGlassTouch], light
/// follows the finger.
///
/// Cost: one backdrop read per surface. Keep glass to bars, floating controls
/// and overlays, not every card in a long list. See [AeroGlassGroup] and
/// [AeroThemeData.glassQuality] for ways to make it cheaper.
class AeroGlass extends StatelessWidget {
  const AeroGlass({
    super.key,
    this.child,
    this.material = AeroGlassMaterial.regular,
    this.borderRadius = BorderRadius.zero,
    this.tint,
    this.padding,
    this.shadow = true,
    this.quality,
  });

  final Widget? child;
  final AeroGlassMaterial material;

  /// The shape. Use a large radius (999) for capsules and circles.
  final BorderRadius borderRadius;

  /// Colors the glass. `null` leaves it neutral, with a hint of the theme's
  /// surface color.
  final AeroColor? tint;
  final EdgeInsetsGeometry? padding;

  /// A soft shadow around, not under, the glass.
  final bool shadow;

  /// Overrides the theme's quality for this surface.
  final AeroGlassQuality? quality;

  /// Whether the lens works here: the renderer is Impeller or Flutter web, and
  /// `aero_glass.frag` has loaded. While it is false,
  /// [AeroGlassQuality.liquid] draws as [AeroGlassQuality.full].
  static ValueListenable<bool> get liquidReady => _Lens.ready;

  /// Loads the lens ahead of time, so the first surface has it from its first
  /// frame. Optional: surfaces load it themselves. Completes with whether it is
  /// usable; never throws.
  static Future<bool> precacheLiquid() => _Lens.load();

  @override
  Widget build(BuildContext context) {
    final wanted = quality ?? aeroGlassQuality(context);
    if (wanted == AeroGlassQuality.liquid) _Lens.load();
    // The listener is there at every quality, so switching never rebuilds the
    // child's state.
    return ValueListenableBuilder(
      valueListenable: _Lens.ready,
      builder: (context, ready, _) =>
          _build(context, wanted == AeroGlassQuality.liquid && !ready ? AeroGlassQuality.full : wanted),
    );
  }

  Widget _build(BuildContext context, AeroGlassQuality q) {
    final theme = AeroTheme.of(context);
    final colors = theme.colors;
    final pressed = AeroInteraction.of(context).contains(AeroState.pressed);
    final dark = theme.isDark;
    final direction = Directionality.of(context);

    final base = (tint ?? AeroColor.surface).resolve(colors);
    final tinted = tint != null && tint != AeroColor.surface;
    final alpha = switch (q) {
      AeroGlassQuality.solid => 1.0,
      _ when tinted => 0.82,
      AeroGlassQuality.reduced => (dark ? material.darkTint : material.lightTint) + 0.12,
      // The face tone already keeps text readable; this only adds a hint of
      // the theme's surface.
      AeroGlassQuality.full || AeroGlassQuality.liquid => switch (material) {
        AeroGlassMaterial.clear => 0.0,
        AeroGlassMaterial.thin => 0.06,
        AeroGlassMaterial.regular => 0.1,
        AeroGlassMaterial.thick => 0.3,
      },
    };
    final fill = base.withValues(alpha: (base.a * alpha).clamp(0.0, 1.0));
    final foreground = !tinted
        ? colors.foreground
        : switch (tint!.role) {
            AeroColorRole.accent => colors.onAccent,
            AeroColorRole.destructive => colors.onDestructive,
            _ => AeroThemeData.onColor(base.withValues(alpha: 1)),
          };

    final liquid = q == AeroGlassQuality.liquid;
    final join = liquid && !tinted ? _JoinScope.of(context) : null;

    Widget body = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child ?? const SizedBox.shrink()),
      ),
    );

    // The lens lays its own tint, under the light on the rim.
    body = DecoratedBox(
      decoration: liquid ? const BoxDecoration() : BoxDecoration(color: fill),
      child: body,
    );

    // Kept in the tree at every quality, so switching quality never rebuilds
    // the child's state; `enabled: false` skips the backdrop read entirely.
    body = _GlassFilter(
      filter: _filterFor(material, q, dark),
      backdropGroupKey: BackdropGroup.of(context)?.backdropKey,
      enabled: q != AeroGlassQuality.solid,
      join: join,
      lens: liquid
          ? _LensSpec(
              radius: borderRadius,
              direction: direction,
              clear: material == AeroGlassMaterial.clear,
              blur: material.blur,
              face: dark ? material.dark : material.light,
              tint: fill,
              dark: dark,
            )
          : null,
      child: body,
    );

    body = ClipRRect(borderRadius: borderRadius, child: body);

    return CustomPaint(
      painter: shadow && join == null ? _GlassShadowPainter(borderRadius, _shadows(theme), direction) : null,
      foregroundPainter: _GlassLightPainter(
        borderRadius,
        direction,
        dark: dark,
        // The lens draws its own rim.
        rim: !liquid,
        tinted: tinted,
        pressed: pressed,
        touch: _TouchScope.of(context),
        screen: MediaQuery.maybeSizeOf(context),
        toLocal: (global) {
          final box = context.findRenderObject();
          return box is RenderBox && box.attached ? box.globalToLocal(global) : global;
        },
      ),
      child: body,
    );
  }

  /// Glass is told apart by its edge, so its shadow is faint. Thick glass holds
  /// dialogs, which have to stand off the page.
  List<BoxShadow> _shadows(AeroThemeData theme) {
    if (material == AeroGlassMaterial.thick) return theme.shadow(AeroElevation.lg);
    if (theme.isDark || theme.shadowScale == 0) return const [];
    return [
      BoxShadow(
        color: Color.fromRGBO(0, 0, 0, (0.07 * theme.shadowScale).clamp(0, 1)),
        blurRadius: 16,
        offset: const Offset(0, 7),
      ),
    ];
  }

  static final Map<(AeroGlassMaterial, AeroGlassQuality, bool), ui.ImageFilter> _filters = {};

  /// Filters are cached so an unchanged surface never marks its layer dirty.
  static ui.ImageFilter _filterFor(AeroGlassMaterial m, AeroGlassQuality q, bool dark) {
    return _filters.putIfAbsent((m, q, dark), () {
      final s = q == AeroGlassQuality.reduced ? m.blur * 0.6 : m.blur;
      final blur = ui.ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.mirror);
      // The lens applies the face tone itself.
      if (q != AeroGlassQuality.full) return blur;
      return ui.ImageFilter.compose(outer: ui.ColorFilter.matrix(_tone(dark ? m.dark : m.light)), inner: blur);
    });
  }

  /// Lightness from 0…1 to black…white, and colour scaled by chroma.
  static List<double> _tone(AeroGlassFace f) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final c = f.chroma;
    final k = f.white - f.black - c;
    final o = f.black * 255;
    return [r * k + c, g * k, b * k, 0, o, r * k, g * k + c, b * k, 0, o, r * k, g * k, b * k + c, 0, o, 0, 0, 0, 1, 0];
  }
}

// ── Touch ─────────────────────────────────────────────────────────────────

/// Makes the glass inside it respond to a finger the way a drop of water
/// would: it stretches toward a drag, springs back on release, and lights up
/// under the touch.
///
/// ```dart
/// AeroGlassTouch(
///   child: AeroPressable(onPressed: open, child: AeroGlass(child: icon)),
/// )
/// ```
///
/// It only watches the pointer. Taps, focus and semantics stay with whatever
/// is inside. Under reduced motion the light remains and the stretch does not.
/// Glass buttons already have it.
class AeroGlassTouch extends StatefulWidget {
  const AeroGlassTouch({super.key, required this.child, this.enabled = true, this.stretch = 1});

  final Widget child;
  final bool enabled;

  /// How far it gives. 0 only lights up; 1 is a small button.
  final double stretch;

  @override
  State<AeroGlassTouch> createState() => _AeroGlassTouchState();
}

class _AeroGlassTouchState extends State<AeroGlassTouch> with TickerProviderStateMixin {
  late final _x = AnimationController.unbounded(vsync: this, value: 0);
  late final _y = AnimationController.unbounded(vsync: this, value: 0);
  late final _glow = AnimationController.unbounded(vsync: this, value: 0);
  late final _touch = _Touch(_glow);
  late final _pull = Listenable.merge([_x, _y]);

  int? _pointer;
  Offset _down = Offset.zero;
  Offset _from = Offset.zero;
  Offset _origin = Offset.zero;

  Offset _place() => (context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero);

  @override
  void didUpdateWidget(AeroGlassTouch old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) _release();
  }

  @override
  void dispose() {
    _touch.dispose();
    _x.dispose();
    _y.dispose();
    _glow.dispose();
    super.dispose();
  }

  void _start(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null) return;
    _pointer = e.pointer;
    _down = e.position;
    _origin = _place();
    // A grab mid-spring carries on from where the glass is.
    _from = Offset(_x.value, _y.value);
    _touch.position = e.position;
    final motion = AeroTheme.of(context).motion;
    _glow.springTo(1, motion.snappy, velocity: _glow.velocity);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    // The page is scrolling: this drag is not ours.
    if ((_place() - _origin).distanceSquared > 1) return _release();
    _touch.position = e.position;
    if (aeroReduceMotion(context) || widget.stretch == 0) return;
    // The further it is pulled, the harder it resists.
    final d = e.position - _down;
    final give = 0.5 * widget.stretch / (1 + d.distance / 90);
    _x.value = _from.dx + d.dx * give;
    _y.value = _from.dy + d.dy * give;
  }

  void _end(PointerEvent e) {
    if (e.pointer == _pointer) _release();
  }

  void _release() {
    if (_pointer == null) return;
    _pointer = null;
    final motion = AeroTheme.of(context).motion;
    _glow.springTo(0, motion.smooth, velocity: _glow.velocity);
    if (aeroReduceMotion(context)) {
      _x.value = _y.value = 0;
      return;
    }
    _x.springTo(0, motion.bouncy);
    _y.springTo(0, motion.bouncy);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _start,
      onPointerMove: _move,
      onPointerUp: _end,
      onPointerCancel: _end,
      child: AnimatedBuilder(
        animation: _pull,
        builder: (context, child) => _Stretch(pull: Offset(_x.value, _y.value), child: child),
        child: _TouchScope(touch: _touch, child: widget.child),
      ),
    );
  }
}

/// Where the finger is, and how strongly the glass lights up there.
class _Touch extends ChangeNotifier {
  _Touch(this._glow) {
    _glow.addListener(notifyListeners);
  }

  final AnimationController _glow;
  double get glow => _glow.value.clamp(0.0, 1.0);

  Offset _position = Offset.zero;

  /// Global.
  Offset get position => _position;
  set position(Offset value) {
    if (value == _position) return;
    _position = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _glow.removeListener(notifyListeners);
    super.dispose();
  }
}

class _TouchScope extends InheritedWidget {
  const _TouchScope({required this.touch, required super.child});

  final _Touch touch;

  static _Touch? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_TouchScope>()?.touch;

  @override
  bool updateShouldNotify(_TouchScope old) => old.touch != touch;
}

/// Lengthens its child along [pull], thins it across, and holds the far edge
/// nearly still.
class _Stretch extends SingleChildRenderObjectWidget {
  const _Stretch({required this.pull, super.child});

  final Offset pull;

  @override
  _RenderStretch createRenderObject(BuildContext context) => _RenderStretch(pull);

  @override
  void updateRenderObject(BuildContext context, _RenderStretch renderObject) => renderObject.pull = pull;
}

class _RenderStretch extends RenderProxyBox {
  _RenderStretch(this._pull);

  Offset _pull;
  set pull(Offset value) {
    if (value == _pull) return;
    _pull = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  Matrix4? get _matrix {
    if (_pull == Offset.zero || size.isEmpty) return null;
    final gx = (_pull.dx.abs() / size.width * 0.5).clamp(0.0, 0.35);
    final gy = (_pull.dy.abs() / size.height * 0.5).clamp(0.0, 0.35);
    final sx = 1 + gx - 0.3 * gy, sy = 1 + gy - 0.3 * gx;
    final dx = _pull.dx * 0.15 + _pull.dx.sign * gx * size.width / 2;
    final dy = _pull.dy * 0.15 + _pull.dy.sign * gy * size.height / 2;
    final cx = size.width / 2, cy = size.height / 2;
    return Matrix4.identity()
      ..setEntry(0, 0, sx)
      ..setEntry(1, 1, sy)
      ..setEntry(0, 3, cx - cx * sx + dx)
      ..setEntry(1, 3, cy - cy * sy + dy);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => result.addWithPaintTransform(
    transform: _matrix,
    position: position,
    hitTest: (result, position) => super.hitTestChildren(result, position: position),
  );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final m = _matrix;
    if (m != null) transform.multiply(m);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final m = _matrix;
    if (m == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(needsCompositing, offset, m, super.paint, oldLayer: layer as TransformLayer?);
  }
}

// ── Lens ──────────────────────────────────────────────────────────────────

/// Loads the lens shader once for the whole app.
abstract final class _Lens {
  static const _file = 'aero_glass.frag';

  /// Whether a surface captures its backdrop itself, because the renderer
  /// cannot run a shader as a backdrop filter.
  static bool get captures => kIsWeb && !ui.ImageFilter.isShaderFilterSupported;
  static final ready = ValueNotifier(false);
  static late final ui.FragmentProgram program;
  static Future<bool>? _loading;

  static Future<bool> load() => _loading ??= _load();

  static Future<bool> _load() async {
    if (!captures && !ui.ImageFilter.isShaderFilterSupported) return false;
    try {
      // The asset's path depends on where the Aero files live, so look it up.
      final assets = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets();
      final key = assets.where((a) => a.split('/').last == _file).firstOrNull;
      if (key == null) {
        debugPrint(
          'Aero: $_file is not declared under `flutter: shaders:` in pubspec.yaml, '
          'so liquid glass draws as full.',
        );
        return false;
      }
      program = await ui.FragmentProgram.fromAsset(key);
      return ready.value = true;
    } catch (e) {
      debugPrint('Aero: could not load $_file, so liquid glass draws as full. $e');
      return false;
    }
  }
}

/// Where a soft edge starts and ends, as alignments, and how strong it gets.
typedef _Ramp = ({Alignment from, Alignment to, double strength});

/// What the lens needs to know about a surface, apart from where it is.
@immutable
class _LensSpec {
  const _LensSpec({
    required this.radius,
    required this.direction,
    required this.clear,
    required this.blur,
    required this.face,
    required this.tint,
    required this.dark,
  }) : ramp = null;

  /// A soft edge instead of a surface; see [AeroSoftEdge].
  const _LensSpec.edge({required this.blur, required _Ramp this.ramp})
    : radius = BorderRadius.zero,
      direction = TextDirection.ltr,
      clear = false,
      face = const (black: 0, white: 1, chroma: 1),
      tint = const Color(0x00000000),
      dark = false;

  final BorderRadius radius;
  final TextDirection direction;
  final _Ramp? ramp;

  /// Crystal: a thin rim and nothing passing straight through, so what is seen
  /// in it stays legible.
  final bool clear;

  /// Blur sigma on a large surface; small ones blur less (see [_LensLayer]).
  final double blur;
  final AeroGlassFace face;
  final Color tint;
  final bool dark;

  @override
  bool operator ==(Object other) =>
      other is _LensSpec &&
      other.ramp == ramp &&
      other.radius == radius &&
      other.direction == direction &&
      other.clear == clear &&
      other.blur == blur &&
      other.face == face &&
      other.tint == tint &&
      other.dark == dark;

  @override
  int get hashCode => Object.hash(radius, direction, clear, blur, face, tint, dark, ramp);
}

/// The surfaces that merge into one shape, in the order they appeared.
class _Join {
  static const max = 8;
  final members = <_RenderGlassFilter>[];
  _RenderJoinLens? lens;

  bool draws(_RenderGlassFilter member) {
    final i = members.indexOf(member);
    return lens != null && i >= 0 && i < max;
  }
}

class _JoinScope extends InheritedWidget {
  const _JoinScope({required this.join, required super.child});

  final _Join? join;

  static _Join? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_JoinScope>()?.join;

  @override
  bool updateShouldNotify(_JoinScope old) => old.join != join;
}

/// Draws one lens for every member of [join], under all of them.
class _JoinLens extends SingleChildRenderObjectWidget {
  const _JoinLens({required this.join, required this.merge, super.child});

  final _Join join;
  final double merge;

  @override
  _RenderJoinLens createRenderObject(BuildContext context) => _RenderJoinLens(join, merge);

  @override
  void updateRenderObject(BuildContext context, _RenderJoinLens renderObject) => renderObject.merge = merge;
}

class _RenderJoinLens extends RenderProxyBox {
  _RenderJoinLens(this.join, this._merge) {
    join.lens = this;
  }

  final _Join join;

  double _merge;
  set merge(double value) {
    if (value == _merge) return;
    _merge = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  final _clip = LayerHandle<ClipRectLayer>();
  final _handle = LayerHandle<_LensLayer>();

  @override
  bool get alwaysNeedsCompositing => _merge > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final members = [
      for (final m in join.members.take(_Join.max))
        if (m.enabled) m,
    ];
    if (_merge > 0 && members.isNotEmpty) {
      final lens = _handle.layer ??= _LensLayer(_Lens.program.fragmentShader());
      lens.configure(
        spec: members.first._lens!,
        offset: offset,
        merge: _merge,
        screen: _screenOf(this),
        shapes: () => [
          for (final m in members)
            if (m.attached && m.hasSize) m.shapeIn(this),
        ],
      );
      _clip.layer = context.pushClipRect(
        true,
        offset,
        (Offset.zero & size).inflate(_merge + 24),
        (context, offset) => context.pushLayer(lens, (_, _) {}, offset),
        oldLayer: _clip.layer,
      );
    } else {
      _clip.layer = null;
      _handle.layer = null;
    }
    super.paint(context, offset);
  }

  @override
  void dispose() {
    _clip.layer = null;
    _handle.layer = null;
    super.dispose();
  }
}

/// A [BackdropFilter] that can add the lens on top of its own filter.
class _GlassFilter extends BackdropFilter {
  const _GlassFilter({
    required ui.ImageFilter super.filter,
    super.backdropGroupKey,
    super.enabled,
    this.lens,
    this.join,
    super.child,
  });

  final _LensSpec? lens;
  final _Join? join;

  @override
  _RenderGlassFilter createRenderObject(BuildContext context) =>
      _RenderGlassFilter(filter!, enabled: enabled, backdropKey: backdropGroupKey)
        ..lens = lens
        ..join = join;

  @override
  void updateRenderObject(BuildContext context, _RenderGlassFilter renderObject) {
    renderObject
      ..filter = filter!
      ..enabled = enabled
      ..backdropKey = backdropGroupKey
      ..lens = lens
      ..join = join;
  }
}

class _RenderGlassFilter extends RenderBackdropFilter {
  _RenderGlassFilter(ui.ImageFilter filter, {super.enabled, super.backdropKey}) : super(filter: filter);

  _LensSpec? _lens;
  set lens(_LensSpec? value) {
    if (value == _lens) return;
    _lens = value;
    markNeedsPaint();
  }

  _Join? _join;
  set join(_Join? value) {
    if (value == _join) return;
    if (attached) _leave();
    _join = value;
    if (attached) _enter();
    markNeedsPaint();
  }

  void _enter() {
    _join?.members.add(this);
    _join?.lens?.markNeedsPaint();
  }

  void _leave() {
    _join?.members.remove(this);
    final lens = _join?.lens;
    if (lens != null && lens.attached) lens.markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _enter();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  final _handle = LayerHandle<_LensLayer>();

  _Shape shapeIn(RenderBox ancestor) {
    final m = getTransformTo(ancestor);
    final rect = MatrixUtils.transformRect(m, Offset.zero & size);
    final scale = size.shortestSide == 0 ? 1.0 : rect.shortestSide / size.shortestSide;
    return _Shape.of(_lens!, Offset.zero & size, center: rect.center, scale: scale, size: rect.size);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final spec = _lens;
    if (spec == null || !enabled || size.isEmpty) {
      _handle.layer = null;
      super.paint(context, offset);
      return;
    }
    layer = null;
    if (_join?.draws(this) ?? false) {
      _handle.layer = null;
    } else {
      final lens = _handle.layer ??= _LensLayer(_Lens.program.fragmentShader());
      final bounds = Offset.zero & size;
      lens.configure(
        spec: spec,
        offset: offset,
        backdropKey: backdropKey,
        shapes: () => [_Shape.of(spec, bounds)],
        screen: _screenOf(this),
      );
      // The lens holds nothing: the content is painted after it, so glass
      // inside glass reads the page in the same coordinates.
      context.pushLayer(lens, (_, _) {}, offset);
    }
    context.paintChild(child!, offset);
  }

  @override
  void dispose() {
    _handle.layer = null;
    super.dispose();
  }
}

/// One rounded rectangle, as the shader takes it.
class _Shape {
  const _Shape(this.center, this.half, this.radii);

  factory _Shape.of(_LensSpec spec, Rect bounds, {Offset? center, double scale = 1, Size? size}) {
    final r = spec.radius.resolve(spec.direction).toRRect(bounds).scaleRadii();
    final s = size ?? bounds.size;
    return _Shape(center ?? bounds.center, Size(s.width / 2, s.height / 2), [
      for (final v in [r.tlRadiusX, r.trRadiusX, r.brRadiusX, r.blRadiusX]) v * scale,
    ]);
  }

  final Offset center;
  final Size half;
  final List<double> radii;

  /// Glass that ends where the screen does has no edge there. Its square sides
  /// that meet [page] move out by [by], and take their rim with them.
  _Shape runOff(Rect page, double by) {
    final r = Rect.fromCenter(center: center, width: half.width * 2, height: half.height * 2);
    final o = _offPage(r, page, radii);
    if (o == EdgeInsets.zero) return this;
    final grown = (o * by).inflateRect(r);
    return _Shape(grown.center, grown.size / 2, radii);
  }
}

/// The whole view, in logical pixels.
Rect? _screenOf(RenderObject object) {
  var root = object;
  while (root.parent != null) {
    root = root.parent!;
  }
  return root is RenderView ? Offset.zero & root.size : null;
}

/// 1 for each side of [r] that is square and lies on or past the edge of
/// [page], and 0 for the rest. [radii] run clockwise from the top left.
EdgeInsets _offPage(Rect r, Rect page, List<double> radii) {
  final [tl, tr, br, bl] = [for (final v in radii) v == 0];
  return EdgeInsets.fromLTRB(
    tl && bl && r.left <= page.left + 0.5 ? 1 : 0,
    tl && tr && r.top <= page.top + 0.5 ? 1 : 0,
    tr && br && r.right >= page.right - 0.5 ? 1 : 0,
    bl && br && r.bottom >= page.bottom - 0.5 ? 1 : 0,
  );
}

/// Works out where the surface is on screen each time the scene is built. A
/// scroll or a route transition can move it without repainting it, and the
/// lens has to follow.
class _LensLayer extends BackdropFilterLayer {
  _LensLayer(this._shader);

  final ui.FragmentShader _shader;
  late _LensSpec _spec;
  late Offset _offset;
  late List<_Shape> Function() _shapes;
  double _merge = 0;
  Rect? _screen;
  List<double>? _uniforms;
  ui.ImageFilter? _filter;

  void configure({
    required _LensSpec spec,
    required Offset offset,
    required List<_Shape> Function() shapes,
    double merge = 0,
    Rect? screen,
    BackdropKey? backdropKey,
  }) {
    if (_uniforms != null && spec.blur != _spec.blur) _uniforms = null;
    _spec = spec;
    _offset = offset;
    _shapes = shapes;
    _merge = merge;
    _screen = screen;
    if (backdropKey != this.backdropKey) this.backdropKey = backdropKey;
  }

  @override
  bool get alwaysNeedsAddToScene => true;

  // Always added, so there is nothing to mark. The inherited setters call this
  // and would otherwise assert.
  @override
  // ignore: must_call_super
  void markNeedsAddToScene() {}

  @override
  ui.ImageFilter? get filter {
    if (_uniforms == null) _locate(_chain());
    return _filter;
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final chain = _chain();
    _locate(chain);
    if (_Lens.captures) {
      _addCaptured(builder, chain);
    } else {
      super.addToScene(builder);
    }
  }

  /// This layer and every one above it, innermost first.
  List<ContainerLayer> _chain() {
    final chain = <ContainerLayer>[this];
    for (var l = parent; l != null; l = l.parent) {
      chain.add(l);
    }
    return chain;
  }

  // ── Flutter web ──

  ui.Image? _image;

  /// Draws the lens over an image of everything painted before it.
  void _addCaptured(ui.SceneBuilder builder, List<ContainerLayer> chain) {
    final region = _region;
    final back = Matrix4.tryInvert(_transform);
    if (region == null || region.isEmpty || back == null) {
      engineLayer = null;
      return;
    }
    // A blurred backdrop has no fine detail, so it is captured smaller.
    final pixel = _transform.getMaxScaleOnAxis();
    final sigma = _sigma * pixel;
    final k = sigma <= 4 ? 1.0 : math.max(0.2, 4 / sigma);
    final width = (region.width * k).ceil(), height = (region.height * k).ceil();
    final image = _capture(chain, region, k, sigma * k, width, height);

    _shader
      ..setFloat(0, region.width)
      ..setFloat(1, region.height)
      ..setFloat(2, _uniforms![2] - region.left)
      ..setFloat(3, _uniforms![3] - region.top)
      ..setImageSampler(0, image, filterQuality: ui.FilterQuality.low);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(Offset.zero & region.size, ui.Paint()..shader = _shader);
    final picture = recorder.endRecording();
    back.translateByDouble(region.left, region.top, 0, 1);
    engineLayer = builder.pushTransform(back.storage, oldLayer: engineLayer as ui.TransformEngineLayer?);
    builder.addPicture(Offset.zero, picture);
    builder.pop();
    picture.dispose();
    // The last frame, which used the old image, is done with it by now.
    _image?.dispose();
    _image = image;
  }

  static ui.Image _capture(List<ContainerLayer> chain, Rect region, double k, double sigma, int width, int height) {
    final scene = ui.SceneBuilder();
    if (sigma > 0.5) scene.pushImageFilter(ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal));
    final view = Matrix4.diagonal3Values(k, k, 1)..translateByDouble(-region.left, -region.top, 0, 1);
    scene.pushTransform(view.storage);
    // From the root in: what each ancestor painted before the next one.
    for (var i = chain.length - 1; i > 0; i--) {
      final until = chain[i - 1];
      if (identical(chain[i].firstChild, until)) continue;
      var pushed = 0;
      for (var j = chain.length - 1; j >= i; j--) {
        final layer = chain[j];
        switch (layer) {
          case ClipRectLayer(:final clipRect?):
            scene.pushClipRect(clipRect, clipBehavior: layer.clipBehavior);
            pushed++;
          case ClipRRectLayer(:final clipRRect?):
            scene.pushClipRRect(clipRRect, clipBehavior: layer.clipBehavior);
            pushed++;
          case ClipPathLayer(:final clipPath?):
            scene.pushClipPath(clipPath, clipBehavior: layer.clipBehavior);
            pushed++;
          default:
        }
        final m = Matrix4.identity();
        layer.applyTransform(chain[j - 1], m);
        if (!m.isIdentity()) {
          scene.pushTransform(m.storage);
          pushed++;
        }
      }
      for (var c = chain[i].firstChild; c != null && !identical(c, until); c = c.nextSibling) {
        _retain(scene, c);
      }
      for (; pushed > 0; pushed--) {
        scene.pop();
      }
    }
    final built = scene.build();
    final image = built.toImageSync(width, height);
    built.dispose();
    return image;
  }

  /// Adds a layer that is already part of this frame, without rebuilding it.
  static void _retain(ui.SceneBuilder scene, Layer layer) {
    if (layer is PictureLayer) {
      final picture = layer.picture;
      if (picture != null) scene.addPicture(Offset.zero, picture);
    } else if (layer is ContainerLayer) {
      // ignore: invalid_use_of_protected_member
      final built = layer.engineLayer;
      if (built != null) {
        scene.addRetained(built);
      } else {
        for (var c = layer.firstChild; c != null; c = c.nextSibling) {
          _retain(scene, c);
        }
      }
    }
  }

  // ── Both ──

  /// Logical to device pixels, at this layer.
  Matrix4 _transform = Matrix4.identity();

  /// What the shader has to see, in device pixels. Only kept for captures.
  Rect? _region;
  double _sigma = 0;

  void _locate(List<ContainerLayer> chain) {
    final m = Matrix4.identity();
    // The engine gives a surface inside another backdrop filter a texture of
    // just that filter's clip, so positions count from there.
    var pass = Offset.zero;
    Rect? clip;
    Rect? screen;
    for (var i = chain.length - 1; i > 0; i--) {
      final layer = chain[i];
      final bounds = switch (layer) {
        ClipRectLayer() => layer.clipRect,
        ClipRRectLayer() => layer.clipRRect?.outerRect,
        ClipPathLayer() => layer.clipPath?.getBounds(),
        _ => null,
      };
      if (bounds != null) {
        final r = MatrixUtils.transformRect(m, bounds);
        clip = clip?.intersect(r) ?? r;
      } else if (layer is BackdropFilterLayer && clip != null) {
        pass = Offset(math.max(0, clip.left.floorToDouble()), math.max(0, clip.top.floorToDouble()));
      }
      layer.applyTransform(chain[i - 1], m);
      // The root layer holds the pixel ratio.
      if (i == chain.length - 1 && _screen != null) screen = MatrixUtils.transformRect(m, _screen!);
    }
    _transform = m;
    if (_Lens.captures) pass = Offset.zero;
    final origin = MatrixUtils.transformPoint(m, _offset) - pass;
    final a = m.entry(0, 0), b = m.entry(1, 0), c = m.entry(0, 1), d = m.entry(1, 1);
    var det = a * d - b * c;
    if (det.abs() < 1e-9) det = 1e-9;

    final shapes = _shapes();
    // A small control has a thin rim and a card a wide one, so the middle of
    // both stays flat. The smallest member sets it for a merged shape.
    final side = shapes.fold(double.infinity, (v, s) => math.min(v, s.half.shortestSide * 2));
    final rim = side.isFinite ? (side * (_spec.clear ? 0.16 : 0.25)).clamp(2.67, 20.0) : 2.67;
    final ramp = _spec.ramp;
    if (ramp == null && screen != null && shapes.length == 1 && b.abs() < 1e-6 && c.abs() < 1e-6 && a > 0 && d > 0) {
      final at = origin + pass;
      final s = screen.shift(-at);
      final page = Rect.fromLTRB(s.left / a, s.top / d, s.right / a, s.bottom / d);
      shapes[0] = shapes[0].runOff(page, rim * 2);
    }
    final face = _spec.face;
    final tint = _spec.tint;
    final next = <double>[
      1, 1, // The engine writes the backdrop's size here.
      origin.dx, origin.dy,
      d / det, -b / det, -c / det, a / det,
      a, b, c, d,
      // Dark glass follows the page until it would be too bright for white text.
      face.black, _spec.dark ? math.min(1, face.white + 0.45) : face.white, face.white, face.chroma,
      tint.r, tint.g, tint.b, tint.a,
      rim, 1, _spec.dark ? 0.26 : 0.3, _spec.dark ? 0 : 0.3,
      if (ramp != null) ...[0, ramp.strength, 0, 0] else ...[shapes.length.toDouble(), _merge, _spec.dark ? 1 : 0, _merge > 0 ? 1 : 0],
      _spec.clear ? 1.3 : 1.92, _spec.clear ? 0 : 0.4,
      for (var i = 0; i < _Join.max; i++)
        if (i == 0 && ramp != null) ...[
          for (final a in [ramp.from, ramp.to]) ...[
            shapes[0].center.dx + a.x * shapes[0].half.width,
            shapes[0].center.dy + a.y * shapes[0].half.height,
          ],
        ] else if (i < shapes.length) ...[
          shapes[i].center.dx,
          shapes[i].center.dy,
          shapes[i].half.width,
          shapes[i].half.height,
        ] else ...const [0, 0, 0, 0],
      for (var i = 0; i < _Join.max; i++)
        if (i < shapes.length) ...shapes[i].radii else ...const [0, 0, 0, 0],
    ];
    // On a small control there is little to read and the bend is what shows, so
    // it blurs half as much as a card.
    final grown = side.isFinite ? ((side - 48) / 72).clamp(0.0, 1.0) : 0.0;
    final sigma = ramp != null ? _spec.blur : _spec.blur * (0.45 + 0.55 * grown);
    if (_Lens.captures) {
      _sigma = sigma;
      Rect? all;
      for (final s in shapes) {
        final one = Rect.fromCenter(center: s.center, width: s.half.width * 2, height: s.half.height * 2);
        all = all?.expandToInclude(one) ?? one;
      }
      // Room for the lip outside the edge, and for what the blur mixes in.
      final reach = all?.shift(_offset).inflate(14 + 2 * sigma + _merge);
      final seen = reach == null ? null : MatrixUtils.transformRect(m, reach);
      final cut = screen == null || seen == null ? seen : seen.intersect(screen);
      _region = cut == null || cut.width <= 0 || cut.height <= 0
          ? null
          : Rect.fromLTRB(cut.left.floorToDouble(), cut.top.floorToDouble(), cut.right.ceilToDouble(), cut.bottom.ceilToDouble());
    }
    if (listEquals(next, _uniforms)) return;
    _uniforms = next;
    for (final (i, v) in next.indexed) {
      _shader.setFloat(i, v);
    }
    if (_Lens.captures) return;
    _filter = ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(_shader),
      inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.mirror),
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    _shader.dispose();
    super.dispose();
  }
}

// ── Soft edge ─────────────────────────────────────────────────────────────

/// Blurs and washes out what is behind it, more and more toward [edge], with no
/// line where it starts. Use it where content runs under a bar or off a page.
///
/// It draws nothing at [strength] 0. At [AeroGlassQuality.reduced] it blurs in
/// fewer steps; at [AeroGlassQuality.solid] it only fades to [color].
class AeroSoftEdge extends StatelessWidget {
  const AeroSoftEdge({super.key, required this.edge, this.strength = 1, this.color, this.wash = 0.8, this.blur = 12, this.hold = 0})
    : assert(hold >= 0 && hold < 1);

  /// The side the content disappears at.
  final AxisDirection edge;
  final double strength;

  /// What the content fades to. Defaults to the page background.
  final AeroColor? color;

  /// How opaque [color] is at the edge.
  final double wash;

  /// Blur sigma at the edge.
  final double blur;

  /// How much of the depth, from the edge, is at full strength, such as the part
  /// under a bar's title. The rest is the way there.
  final double hold;

  @override
  Widget build(BuildContext context) {
    if (strength <= 0) return const SizedBox.expand();
    final quality = aeroGlassQuality(context);
    if (quality == AeroGlassQuality.liquid) _Lens.load();
    return ValueListenableBuilder(
      valueListenable: _Lens.ready,
      builder: (context, ready, _) => _build(context, quality, ready && quality == AeroGlassQuality.liquid),
    );
  }

  Widget _build(BuildContext context, AeroGlassQuality quality, bool lens) {
    final base = (color ?? AeroColor.background).resolve(AeroTheme.of(context).colors);
    final end = switch (edge) {
      AxisDirection.up => Alignment.topCenter,
      AxisDirection.down => Alignment.bottomCenter,
      AxisDirection.left => Alignment.centerLeft,
      AxisDirection.right => Alignment.centerRight,
    };
    final full = quality == AeroGlassQuality.solid ? 1.0 : wash;
    return IgnorePointer(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (lens) ..._ramps(end) else ..._bands(end, quality),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: -end,
                  end: end,
                  stops: [for (var i = 0; i <= 6; i++) (1 - hold) * i / 6],
                  colors: [
                    // Eased, so the wash has no visible start either.
                    for (var i = 0; i <= 6; i++)
                      base.withValues(alpha: base.a * full * strength * Curves.easeInOut.transform(i / 6)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Three blurs, each stronger and starting further in, that fade in over one
  /// another.
  List<Widget> _ramps(Alignment end) => [
    for (final (from, to, amount) in const [(0.0, 0.45, 0.2), (0.2, 0.7, 0.5), (0.45, 1.0, 1.0)])
      _GlassFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur * amount, sigmaY: blur * amount, tileMode: TileMode.mirror),
        backdropGroupKey: null,
        enabled: true,
        join: null,
        lens: _LensSpec.edge(
          blur: blur * amount,
          ramp: (
            from: end * (2 * (1 - hold) * from - 1),
            to: end * (2 * (1 - hold) * to - 1),
            strength: strength.clamp(0.0, 1.0),
          ),
        ),
        child: const SizedBox.expand(),
      ),
  ];

  /// Without the lens: bands, each on top of the wider, softer one before it.
  List<Widget> _bands(Alignment end, AeroGlassQuality quality) {
    final steps = switch (quality) {
      AeroGlassQuality.liquid || AeroGlassQuality.full => 6,
      AeroGlassQuality.reduced => 2,
      AeroGlassQuality.solid => 0,
    };
    final vertical = end.x == 0;
    return [
      for (var i = 0; i < steps; i++)
        Align(
          alignment: end,
          child: FractionallySizedBox(
            heightFactor: vertical ? 1 - (1 - hold) * i / steps : null,
            widthFactor: vertical ? null : 1 - (1 - hold) * i / steps,
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: blur * strength * math.pow((i + 1) / steps, 2),
                  sigmaY: blur * strength * math.pow((i + 1) / steps, 2),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
    ];
  }
}

// ── Painters ──────────────────────────────────────────────────────────────

/// Paints the shadow only outside the shape, so it never shows through.
class _GlassShadowPainter extends CustomPainter {
  _GlassShadowPainter(this.radius, this.shadows, this.direction);

  final BorderRadius radius;
  final List<BoxShadow> shadows;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.resolve(direction).toRRect(Offset.zero & size);
    // Inverse clip: everything except the shape.
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(80))
        ..addRRect(rrect),
    );
    for (final s in shadows) {
      canvas.drawRRect(rrect.shift(s.offset).inflate(s.spreadRadius), s.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassShadowPainter old) =>
      old.radius != radius || old.direction != direction || !listEquals(old.shadows, shadows);
}

/// The rim, where no lens draws it, and the light under a finger.
class _GlassLightPainter extends CustomPainter {
  _GlassLightPainter(
    this.radius,
    this.direction, {
    required this.dark,
    required this.rim,
    required this.tinted,
    required this.pressed,
    required this.touch,
    required this.screen,
    required this.toLocal,
  }) : super(repaint: touch);

  final BorderRadius radius;
  final TextDirection direction;
  final bool dark;
  final bool rim;
  final bool tinted;
  final bool pressed;
  final _Touch? touch;
  final Size? screen;

  /// From global coordinates to the surface's own.
  final Offset Function(Offset global) toLocal;

  static const _white = Color(0xFFFFFFFF);

  @override
  bool hitTest(Offset position) => false;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;
    final rrect = radius.resolve(direction).toRRect(rect);

    final glow = touch?.glow ?? 0;
    if (glow > 0 || pressed) {
      canvas.save();
      canvas.clipRRect(rrect);
      if (glow > 0) {
        canvas.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.radial(toLocal(touch!.position), math.max(56, size.shortestSide * 1.3), [
              _white.withValues(alpha: (dark ? 0.2 : 0.45) * glow),
              _white.withValues(alpha: 0),
            ]),
        );
      } else {
        canvas.drawRect(rect, Paint()..color = _white.withValues(alpha: dark ? 0.06 : 0.14));
      }
      canvas.restore();
    }

    if (!rim) return;
    var edge = rrect;
    if (screen != null && !rrect.isEmpty) {
      final radii = [rrect.tlRadiusX, rrect.trRadiusX, rrect.brRadiusX, rrect.blRadiusX];
      final o = _offPage(rect, toLocal(Offset.zero) & screen!, radii);
      if (o != EdgeInsets.zero) {
        final grown = (o * 4).inflateRect(rect);
        edge = radius.resolve(direction).toRRect(grown);
        canvas.clipRect(rect);
      }
    }
    // A hairline that is darkest at the sides, and light along the top and
    // bottom just inside it.
    canvas.drawRRect(
      edge.deflate(0.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.35, 0.65, 1],
          colors: [
            for (final a in dark ? const [0.0, 0.3, 0.3, 0.0] : const [0.1, 0.22, 0.22, 0.14])
              Color.fromRGBO(0, 0, 0, a),
          ],
        ).createShader(rect),
    );
    final top = dark ? 0.2 : (tinted ? 0.35 : 0.85);
    canvas.drawRRect(
      edge.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.3, 0.7, 1],
          colors: [
            for (final a in [top, 0.04, 0.04, dark ? 0.26 : top * 0.7]) _white.withValues(alpha: a),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassLightPainter old) =>
      old.radius != radius ||
      old.direction != direction ||
      old.dark != dark ||
      old.rim != rim ||
      old.tinted != tinted ||
      old.pressed != pressed ||
      old.touch != touch ||
      old.screen != screen;
}
