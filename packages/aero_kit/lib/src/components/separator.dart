// AeroSeparator: a hairline between content, optionally labelled ("or").
//
// Installed by `aero add separator`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// A thin line that separates content, horizontally or vertically.
///
/// The line is one physical pixel thick by default (a true hairline) and
/// uses the `border` color role. Give it a [label] to put a word in the
/// middle, as in "Continue with email — or — Sign in with a passkey".
///
/// ```dart
/// const AeroSeparator()                     // full-width hairline
/// const AeroSeparator(inset: 16)            // starts 16 in from the start edge
/// const AeroSeparator(label: 'or')          // ——— or ———
/// const AeroSeparator(axis: Axis.vertical, length: 20)
/// ```
///
/// A separator without a label is decorative and hidden from screen readers.
/// With a label, only the label is read.
///
/// A vertical separator fills the height its parent allows. In a `Row` with
/// unbounded height, give it a [length], or wrap the row in `IntrinsicHeight`
/// with `CrossAxisAlignment.stretch`.
class AeroSeparator extends StatelessWidget {
  const AeroSeparator({
    super.key,
    this.axis = Axis.horizontal,
    this.inset = 0,
    this.endInset = 0,
    this.label,
    this.thickness,
    this.length,
    this.className,
    this.style,
  });

  final Axis axis;

  /// Space before the line: from the start edge (horizontal) or the top
  /// (vertical). Follows text direction.
  final double inset;

  /// Space after the line: before the end edge, or the bottom.
  final double endInset;

  /// A short word shown in the middle of the line, such as "or".
  final String? label;

  /// Line thickness in logical pixels. Defaults to one physical pixel.
  final double? thickness;

  /// The line's length along [axis]. Defaults to all the room it is given,
  /// or 16 when that room is unbounded.
  final double? length;

  /// Utility classes. `bg-*` colors the line, `m*-*` adds space around it,
  /// `text-*` styles the label.
  final String? className;
  final AeroStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        background: AeroColor.border,
        foreground: AeroColor.muted,
        textSize: AeroTextSize.xs,
      ),
      className: className,
      style: style,
    );
    final color = (s.background ?? AeroColor.border).resolve(theme.colors);
    final t = thickness ?? 1 / MediaQuery.devicePixelRatioOf(context);
    final horizontal = axis == Axis.horizontal;

    Widget line({double? fixedLength}) => _Line(axis: axis, thickness: t, color: color, length: fixedLength ?? length);

    Widget out;
    if (label == null) {
      out = line();
    } else {
      final text = Padding(
        padding: horizontal
            ? const EdgeInsets.symmetric(horizontal: 12)
            : const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label!,
          style: s.textStyle(theme),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
      out = Semantics(
        label: label,
        excludeSemantics: true,
        child: Flex(
          direction: axis,
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: line()),
            text,
            Expanded(child: line()),
          ],
        ),
      );
    }

    if (inset != 0 || endInset != 0) {
      out = Padding(
        padding: horizontal
            ? EdgeInsetsDirectional.only(start: inset, end: endInset)
            : EdgeInsets.only(top: inset, bottom: endInset),
        child: out,
      );
    }
    final margin = s.margin?.resolve();
    if (margin != null && margin != EdgeInsetsDirectional.zero) {
      out = Padding(padding: margin, child: out);
    }
    return label == null ? ExcludeSemantics(child: out) : out;
  }
}

/// A line that fills its main axis (when bounded) and is [thickness] thick.
/// Reports its thickness as its intrinsic cross size, so it works inside
/// `IntrinsicHeight` / `IntrinsicWidth`.
class _Line extends LeafRenderObjectWidget {
  const _Line({required this.axis, required this.thickness, required this.color, this.length});

  final Axis axis;
  final double thickness;
  final Color color;
  final double? length;

  @override
  _RenderLine createRenderObject(BuildContext context) =>
      _RenderLine(axis, thickness, color, length);

  @override
  void updateRenderObject(BuildContext context, _RenderLine r) {
    r
      ..axis = axis
      ..thickness = thickness
      ..color = color
      ..length = length;
  }
}

class _RenderLine extends RenderBox {
  _RenderLine(this._axis, this._thickness, this._color, this._length);

  Axis _axis;
  set axis(Axis v) {
    if (v == _axis) return;
    _axis = v;
    markNeedsLayout();
  }

  double _thickness;
  set thickness(double v) {
    if (v == _thickness) return;
    _thickness = v;
    markNeedsLayout();
  }

  Color _color;
  set color(Color v) {
    if (v == _color) return;
    _color = v;
    markNeedsPaint();
  }

  double? _length;
  set length(double? v) {
    if (v == _length) return;
    _length = v;
    markNeedsLayout();
  }

  bool get _h => _axis == Axis.horizontal;

  @override
  double computeMinIntrinsicWidth(double height) => _h ? (_length ?? 0) : _thickness;
  @override
  double computeMaxIntrinsicWidth(double height) => _h ? (_length ?? 0) : _thickness;
  @override
  double computeMinIntrinsicHeight(double width) => _h ? _thickness : (_length ?? 0);
  @override
  double computeMaxIntrinsicHeight(double width) => _h ? _thickness : (_length ?? 0);

  Size _sizeFor(BoxConstraints c) {
    final maxMain = _h ? c.maxWidth : c.maxHeight;
    final main = _length ?? (maxMain.isFinite ? maxMain : 16.0);
    return c.constrain(_h ? Size(main, _thickness) : Size(_thickness, main));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _sizeFor(constraints);

  @override
  void performLayout() => size = _sizeFor(constraints);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_color.a == 0) return;
    // Centered in the cross axis, in case the parent stretched the box.
    final rect = _h
        ? Rect.fromLTWH(offset.dx, offset.dy + (size.height - _thickness) / 2, size.width, _thickness)
        : Rect.fromLTWH(offset.dx + (size.width - _thickness) / 2, offset.dy, _thickness, size.height);
    context.canvas.drawRect(rect, Paint()..color = _color);
  }
}
