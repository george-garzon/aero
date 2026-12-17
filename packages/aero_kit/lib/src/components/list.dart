// AeroListSection and AeroListTile: grouped rows for settings and menus.
//
// Installed by `aero add list`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How a list section sits on the page.
enum AeroListVariant {
  /// Rows on a rounded surface card, like iOS's inset grouped lists.
  inset,

  /// Rows straight on the page, edge to edge.
  plain,
}

/// Row height and type size.
enum AeroListTileSize {
  /// Comfortable rows: at least 44 tall (48 on Android), body text.
  regular,

  /// Compact rows with smaller text. Interactive rows still keep the
  /// theme's minimum touch target height.
  dense,
}

/// Tells tiles in a section how to draw: the variant, and whether to draw a
/// separator under themselves.
class _AeroListSlot extends InheritedWidget {
  const _AeroListSlot({required this.variant, required this.divider, required super.child});

  final AeroListVariant variant;
  final bool divider;

  static _AeroListSlot? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AeroListSlot>();

  @override
  bool updateShouldNotify(_AeroListSlot old) => old.variant != variant || old.divider != divider;
}

/// A group of rows with an optional header and footer.
///
/// ```dart
/// AeroListSection(
///   header: 'Notifications',
///   footer: 'Alerts arrive even when the app is closed.',
///   children: [
///     AeroListTile(
///       title: 'Gate changes',
///       trailing: AeroSwitch(value: gate, onChanged: (v) => setState(() => gate = v)),
///     ),
///     AeroListTile(title: 'Language', value: 'English', chevron: true, onPressed: openLanguage),
///   ],
/// )
/// ```
///
/// Separators are drawn by each [AeroListTile] (under every tile but the
/// last), inset past the tile's leading widget so they line up with the
/// title. A custom row that is not an [AeroListTile] draws none; put an
/// `AeroSeparator(inset: 16)` after it if you want one.
///
/// The header is announced as a heading.
class AeroListSection extends StatelessWidget {
  const AeroListSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.variant = AeroListVariant.inset,
    this.className,
    this.style,
  });

  final List<Widget> children;

  /// A short title above the rows, shown in small caps-style uppercase.
  final String? header;

  /// Explanatory text under the rows.
  final String? footer;
  final AeroListVariant variant;

  /// Utility classes for the row container (`bg-surface rounded-xl` for
  /// `inset`, nothing for `plain`).
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final inset = variant == AeroListVariant.inset;
    final s = resolveAeroStyle(
      context,
      base: inset
          ? const AeroStyle(
              background: AeroColor.surface,
              radius: AeroCorner.token(AeroRadius.xl),
              clip: true,
            )
          : null,
      className: className,
      style: style,
    );

    final rows = <Widget>[
      for (var i = 0; i < children.length; i++)
        _AeroListSlot(variant: variant, divider: i < children.length - 1, child: children[i]),
    ];
    final body = buildAeroBox(
      context,
      s,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );

    final small = theme.typography.textStyle(size: AeroTextSize.xs, color: theme.colors.muted);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 6),
            child: Semantics(
              header: true,
              child: Text(
                header!.toUpperCase(),
                style: small.copyWith(letterSpacing: 0.4, fontWeight: theme.typography.strongWeight),
                semanticsLabel: header,
              ),
            ),
          ),
        body,
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 0),
            child: Text(
              footer!,
              style: theme.typography.textStyle(size: AeroTextSize.sm, color: theme.colors.muted),
            ),
          ),
      ],
    );
  }
}

/// One row: a leading icon or avatar, a title and subtitle, a value, and a
/// trailing control or chevron.
///
/// Give it [onPressed] and the whole row becomes one target with a press
/// highlight (no scale), a focus ring, Enter/Space activation and button
/// semantics. Everything in the row is merged into one semantics node, so a
/// screen reader reads "Language, English, button".
///
/// **Toggle rows.** A trailing [AeroSwitch] is tappable on its own. To make
/// the whole row flip it, give the tile the same action and pass [toggled],
/// so the row is announced as a switch and the inner switch's semantics are
/// dropped:
///
/// ```dart
/// AeroListTile(
///   title: 'Gate changes',
///   toggled: gate,
///   onPressed: () => setState(() => gate = !gate),
///   trailing: AeroSwitch(value: gate, onChanged: (v) => setState(() => gate = v)),
/// )
/// ```
class AeroListTile extends StatelessWidget {
  const AeroListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.value,
    this.chevron = false,
    this.onPressed,
    this.onLongPress,
    this.enabled = true,
    this.destructive = false,
    this.toggled,
    this.selected,
    this.size = AeroListTileSize.regular,
    this.haptic = AeroHaptic.none,
    this.semanticLabel,
    this.className,
    this.style,
  });

  final String title;
  final String? subtitle;

  /// An icon, an icon chip or an avatar. Separators start after it.
  final Widget? leading;

  /// A control (switch, badge, button) at the end of the row.
  final Widget? trailing;

  /// Muted text at the end of the row: the current setting ("English").
  final String? value;

  /// Shows a disclosure chevron: the row opens another screen.
  final bool chevron;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  /// `false` dims the row and ignores presses.
  final bool enabled;

  /// Draws the title in the destructive color ("Delete account").
  final bool destructive;

  /// Announces the row as a switch in this state. See the class docs.
  final bool? toggled;

  /// Announces the row as selected, for picker rows with a checkmark.
  final bool? selected;
  final AeroListTileSize size;
  final AeroHaptic haptic;

  /// Read instead of the row's merged text.
  final String? semanticLabel;

  /// Utility classes for the row (padding, background). `pressed:` variants work.
  final String? className;
  final AeroStyle? style;

  bool get _interactive => enabled && (onPressed != null || onLongPress != null);

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final slot = _AeroListSlot.maybeOf(context);
    final dense = size == AeroListTileSize.dense;
    final interactive = _interactive;
    final extent = _LeadingExtent();

    final titleStyle = theme.typography.textStyle(
      size: dense ? AeroTextSize.sm : AeroTextSize.base,
      color: destructive ? c.destructive : c.foreground,
    );
    final subStyle = theme.typography.textStyle(size: dense ? AeroTextSize.xs : AeroTextSize.sm, color: c.muted);

    final minHeight = math.max(dense ? 36.0 : 44.0, interactive ? theme.minTouchTarget : 0.0);

    final Widget row = Row(
      children: [
        if (leading != null)
          _MeasureLeading(
            extent: extent,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: IconTheme.merge(
                data: IconThemeData(color: destructive ? c.destructive : c.foreground, size: dense ? 18 : 20),
                child: leading!,
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: dense ? 6 : 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(title, style: titleStyle),
                if (subtitle != null) Text(subtitle!, style: subStyle),
              ],
            ),
          ),
        ),
        if (value != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                value!,
                style: titleStyle.copyWith(color: c.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: toggled != null ? ExcludeSemantics(child: trailing!) : trailing!,
          ),
        if (chevron)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: ExcludeSemantics(child: _Chevron(color: c.muted.withValues(alpha: 0.7))),
          ),
      ],
    );

    final framed = Builder(builder: (context) {
      final states = AeroInteraction.of(context);
      final s = resolveAeroStyle(
        context,
        base: const AeroStyle(padding: AeroInsets(start: 16, end: 12)),
        className: className,
        style: style,
        states: states,
      );
      final pressed = states.contains(AeroState.pressed);
      final hovered = states.contains(AeroState.hovered);
      final focused = states.contains(AeroState.focused);
      final highlight = s.background?.resolve(c) ??
          (pressed ? c.subtle : hovered ? c.subtle.withValues(alpha: c.subtle.a * 0.5) : null);
      final padding = s.padding?.resolve() ?? EdgeInsetsDirectional.zero;
      return _TileFrame(
        extent: extent,
        startPadding: padding.start,
        divider: slot?.divider ?? false,
        dividerColor: c.border,
        hairline: 1 / MediaQuery.devicePixelRatioOf(context),
        textDirection: Directionality.of(context),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: highlight,
            border: focused ? Border.all(color: c.accent, width: 2) : null,
            borderRadius: focused ? BorderRadius.circular(theme.radii.md) : null,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: padding,
              child: semanticLabel != null ? ExcludeSemantics(child: row) : row,
            ),
          ),
        ),
      );
    });

    Widget tile;
    if (interactive) {
      tile = AeroPressable(
        onPressed: onPressed,
        onLongPress: onLongPress,
        scale: 1,
        showFocusRing: false,
        haptic: haptic,
        isButton: toggled == null,
        toggled: toggled,
        selected: selected,
        semanticLabel: semanticLabel,
        child: framed,
      );
    } else {
      tile = Semantics(
        enabled: enabled ? null : false,
        selected: selected,
        toggled: toggled,
        label: semanticLabel,
        child: framed,
      );
      if (!enabled) {
        // Keeps the press highlight off and blocks taps on inner controls.
        tile = IgnorePointer(child: tile);
      }
    }
    tile = MergeSemantics(child: tile);
    if (!enabled) tile = Opacity(opacity: 0.45, child: tile);
    return tile;
  }
}

/// A small disclosure chevron that points toward the end edge.
class _Chevron extends StatelessWidget {
  const _Chevron({this.color});

  /// Defaults to the muted color.
  final Color? color;
  static const double size = 14;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final turns = rtl ? 0.5 : 0.0;
    return SizedBox.square(
      dimension: size,
      child: Transform.rotate(
        angle: turns * 2 * math.pi,
        child: CustomPaint(painter: _ChevronPainter(color ?? AeroTheme.of(context).colors.muted)),
      ),
    );
  }
}

/// Paints a right-pointing chevron in the middle of its box.
class _ChevronPainter extends CustomPainter {
  _ChevronPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.36, h * 0.18)
      ..lineTo(w * 0.68, h * 0.5)
      ..lineTo(w * 0.36, h * 0.82);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, w * 0.13)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}

// ── Separator plumbing ─────────────────────────────────────────────────────

/// Width of the tile's leading slot, written during layout and read during
/// paint (which always follows layout).
class _LeadingExtent {
  double width = 0;
}

class _MeasureLeading extends SingleChildRenderObjectWidget {
  const _MeasureLeading({required this.extent, required super.child});

  final _LeadingExtent extent;

  @override
  _RenderMeasureLeading createRenderObject(BuildContext context) => _RenderMeasureLeading(extent);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasureLeading r) => r.extent = extent;
}

class _RenderMeasureLeading extends RenderProxyBox {
  _RenderMeasureLeading(this.extent);

  _LeadingExtent extent;

  @override
  void performLayout() {
    super.performLayout();
    extent.width = size.width;
  }
}

/// Paints the hairline under a tile, starting where the title starts.
class _TileFrame extends SingleChildRenderObjectWidget {
  const _TileFrame({
    required this.extent,
    required this.startPadding,
    required this.divider,
    required this.dividerColor,
    required this.hairline,
    required this.textDirection,
    required super.child,
  });

  final _LeadingExtent extent;
  final double startPadding;
  final bool divider;
  final Color dividerColor;
  final double hairline;
  final TextDirection textDirection;

  @override
  _RenderTileFrame createRenderObject(BuildContext context) => _RenderTileFrame()..update(this);

  @override
  void updateRenderObject(BuildContext context, _RenderTileFrame r) => r.update(this);
}

class _RenderTileFrame extends RenderProxyBox {
  late _LeadingExtent extent;
  double startPadding = 0;
  bool divider = false;
  Color dividerColor = const Color(0x00000000);
  double hairline = 1;
  TextDirection textDirection = TextDirection.ltr;

  void update(_TileFrame w) {
    extent = w.extent;
    startPadding = w.startPadding;
    divider = w.divider;
    dividerColor = w.dividerColor;
    hairline = w.hairline;
    textDirection = w.textDirection;
    markNeedsPaint();
  }

  /// Where the hairline starts, from the start edge.
  double get dividerInset => startPadding + extent.width;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    if (!divider) return;
    final inset = dividerInset;
    final width = math.max(0.0, size.width - inset);
    final left = textDirection == TextDirection.rtl ? offset.dx : offset.dx + inset;
    context.canvas.drawRect(
      Rect.fromLTWH(left, offset.dy + size.height - hairline, width, hairline),
      Paint()..color = dividerColor,
    );
  }
}
