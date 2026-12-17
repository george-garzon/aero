// AeroMenu: action menus, showAeroMenu and AeroDropdown.
//
// Installed by `aero add menu` (also installs `popover`). Yours to edit.

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'popover.dart';

/// A row in a menu: an [AeroMenuItem] or an [AeroMenuDivider].
abstract class AeroMenuEntry<T> {
  const AeroMenuEntry();
}

/// A hairline between groups of menu items.
class AeroMenuDivider extends AeroMenuEntry<Never> {
  const AeroMenuDivider();
}

/// One action in a menu.
class AeroMenuItem<T> extends AeroMenuEntry<T> {
  const AeroMenuItem({
    required this.label,
    this.icon,
    this.value,
    this.destructive = false,
    this.enabled = true,
    this.selected = false,
    this.onSelected,
    this.semanticLabel,
  });

  final String label;

  /// Drawn after the label, as on iOS.
  final Widget? icon;

  /// What `showAeroMenu` resolves with when this item is chosen.
  final T? value;

  /// Draws the item in the destructive color.
  final bool destructive;
  final bool enabled;

  /// Shows a checkmark before the label and announces the item as selected.
  final bool selected;

  /// Runs after the menu has closed.
  final VoidCallback? onSelected;

  /// Read instead of [label].
  final String? semanticLabel;

  AeroMenuItem<T> copyWith({bool? selected, VoidCallback? onSelected}) => AeroMenuItem<T>(
        label: label,
        icon: icon,
        value: value,
        destructive: destructive,
        enabled: enabled,
        selected: selected ?? this.selected,
        onSelected: onSelected ?? this.onSelected,
        semanticLabel: semanticLabel,
      );
}

/// Shows [items] in a menu next to [anchor] and resolves with the chosen
/// item's value, or `null` when the menu is dismissed.
///
/// ```dart
/// AeroIconButton(
///   icon: const Icon(Icons.more_horiz_rounded),
///   semanticLabel: 'Trip actions',
///   onPressed: () => showAeroMenu<String>(
///     context: context,
///     items: [
///       AeroMenuItem(label: 'Share trip', value: 'share', onSelected: share),
///       const AeroMenuDivider(),
///       AeroMenuItem(label: 'Cancel trip', value: 'cancel', destructive: true),
///     ],
///   ),
/// )
/// ```
///
/// Built on [showAeroPopover], so it places, flips and dismisses the same
/// way. Press an item and slide: the highlight follows your finger, and the
/// item under it when you lift is chosen. Arrow keys, Home and End move
/// between enabled items; Enter or Space chooses. The selected item, or the
/// first enabled one, takes focus when the menu opens.
Future<T?> showAeroMenu<T>({
  required BuildContext context,
  Object? anchor,
  required List<AeroMenuEntry<T>> items,
  AeroPlacement placement = AeroPlacement.auto,
  bool glass = true,
  double minWidth = 200,
  double maxWidth = 280,
  String? semanticLabel,
  AeroHaptic haptic = AeroHaptic.none,
  bool useRootNavigator = true,
}) {
  assert(anchor == null || anchor is BuildContext || anchor is Rect, 'anchor must be a BuildContext or a Rect');
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final overlayBox = navigator.overlay?.context.findRenderObject() as RenderBox?;
  final Rect rect = switch (anchor) {
    final Rect r => overlayBox == null ? r : MatrixUtils.transformRect(Matrix4.tryInvert(overlayBox.getTransformTo(null)) ?? Matrix4.identity(), r),
    final BuildContext c => aeroAnchorRect(c, ancestor: overlayBox),
    _ => aeroAnchorRect(context, ancestor: overlayBox),
  };
  final theme = AeroTheme.maybeOf(navigator.context) == null ? AeroTheme.of(context) : null;
  final scrim = AeroTheme.of(context).colors.scrim;
  final previousFocus = FocusManager.instance.primaryFocus;
  final future = navigator.push(
    AeroPopoverRoute<T>(
      anchor: rect,
      placement: placement,
      glass: glass,
      minWidth: math.min(minWidth, maxWidth),
      maxWidth: maxWidth,
      padded: false,
      scrollable: false,
      semanticLabel: semanticLabel ?? 'Menu',
      theme: theme,
      barrier: scrim.withValues(alpha: scrim.a * 0.12),
      builder: (context) => AeroMenuList<T>(
        items: items,
        glass: glass,
        haptic: haptic,
        onActivate: (item) {
          Navigator.of(context).pop(item.value);
          item.onSelected?.call();
        },
      ),
    ),
  );
  return future.whenComplete(() => aeroRestoreFocus(previousFocus));
}

/// The rows of a menu, without the panel around them. [showAeroMenu] and
/// `AeroContextMenu` use it; put it in your own surface for an inline menu.
///
/// Scrolls when it gets less height than it needs; a drag that scrolls never
/// chooses an item.
class AeroMenuList<T> extends StatefulWidget {
  const AeroMenuList({
    super.key,
    required this.items,
    required this.onActivate,
    this.glass = false,
    this.autofocus = true,
    this.haptic = AeroHaptic.none,
  });

  final List<AeroMenuEntry<T>> items;

  /// Called with the chosen item. Disabled items are never passed.
  final ValueChanged<AeroMenuItem<T>> onActivate;

  /// The rows sit on glass: secondary text uses the foreground color.
  final bool glass;

  /// Focus the selected (or first enabled) item when first shown.
  final bool autofocus;

  /// Played when an item is chosen; a selection tick also plays as a sliding
  /// finger crosses items. Off by default.
  final AeroHaptic haptic;

  @override
  State<AeroMenuList<T>> createState() => _AeroMenuListState<T>();
}

class _AeroMenuListState<T> extends State<AeroMenuList<T>> {
  final Map<int, FocusNode> _nodes = {};
  final Map<int, GlobalKey> _keys = {};
  int? _highlight;
  bool _tracking = false;
  bool _dragged = false;

  List<AeroMenuEntry<T>> get _items => widget.items;

  bool _enabled(int i) => switch (_items[i]) {
        final AeroMenuItem<T> m => m.enabled,
        _ => false,
      };

  FocusNode _node(int i) => _nodes.putIfAbsent(i, () => FocusNode(debugLabel: 'AeroMenuItem $i'));
  GlobalKey _key(int i) => _keys.putIfAbsent(i, GlobalKey.new);

  int? get _autofocusIndex {
    if (!widget.autofocus) return null;
    for (var i = 0; i < _items.length; i++) {
      if (_enabled(i) && (_items[i] as AeroMenuItem<T>).selected) return i;
    }
    for (var i = 0; i < _items.length; i++) {
      if (_enabled(i)) return i;
    }
    return null;
  }

  @override
  void dispose() {
    for (final n in _nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  int? _indexAt(Offset global) {
    for (final e in _keys.entries) {
      if (!_enabled(e.key)) continue;
      final box = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !box.attached) continue;
      if ((Offset.zero & box.size).contains(box.globalToLocal(global))) return e.key;
    }
    return null;
  }

  void _setHighlight(int? i, {bool fromDrag = false}) {
    if (i == _highlight) return;
    if (fromDrag && i != null && widget.haptic != AeroHaptic.none) aeroHaptic(context, AeroHaptic.selection);
    setState(() => _highlight = i);
  }

  void _activate(int i) {
    if (!_enabled(i)) return;
    final item = _items[i] as AeroMenuItem<T>;
    aeroHaptic(context, widget.haptic);
    widget.onActivate(item);
  }

  void _move(int delta) {
    final enabled = [for (var i = 0; i < _items.length; i++) if (_enabled(i)) i];
    if (enabled.isEmpty) return;
    final current = enabled.indexWhere((i) => _nodes[i]?.hasPrimaryFocus ?? false);
    final next = current < 0
        ? (delta > 0 ? 0 : enabled.length - 1)
        : (current + delta) % enabled.length;
    _node(enabled[next < 0 ? next + enabled.length : next]).requestFocus();
  }

  void _focusEdge(bool last) {
    final enabled = [for (var i = 0; i < _items.length; i++) if (_enabled(i)) i];
    if (enabled.isNotEmpty) _node(last ? enabled.last : enabled.first).requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final autofocus = _autofocusIndex;
    final hasChecks = _items.any((e) => e is AeroMenuItem<T> && e.selected);
    final rows = <Widget>[
      for (var i = 0; i < _items.length; i++)
        switch (_items[i]) {
          final AeroMenuItem<T> item => _AeroMenuRow(
              key: _key(i),
              item: item,
              focusNode: _node(i),
              autofocus: i == autofocus,
              highlighted: _highlight == i,
              reserveCheck: hasChecks,
              onActivate: () => _activate(i),
            ),
          _ => const _AeroMenuRule(),
        },
    ];

    Widget list = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
    list = Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: list);
    list = NotificationListener<ScrollStartNotification>(
      onNotification: (n) {
        if (n.dragDetails != null && _tracking) {
          _tracking = false;
          _setHighlight(null);
        }
        return false;
      },
      child: SingleChildScrollView(child: list),
    );
    list = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        _tracking = true;
        _dragged = false;
        _setHighlight(_indexAt(e.position));
      },
      onPointerMove: (e) {
        if (!_tracking) return;
        _dragged = true;
        _setHighlight(_indexAt(e.position), fromDrag: true);
      },
      onPointerUp: (e) {
        if (!_tracking) return;
        _tracking = false;
        final i = _indexAt(e.position);
        _setHighlight(null);
        if (i != null) _activate(i);
      },
      onPointerCancel: (_) {
        _tracking = false;
        _setHighlight(null);
      },
      child: MouseRegion(
        onHover: (e) {
          if (!_tracking && !_dragged) _setHighlight(_indexAt(e.position));
          _dragged = false;
        },
        onExit: (_) {
          if (!_tracking) _setHighlight(null);
        },
        child: list,
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.home): () => _focusEdge(false),
        const SingleActivator(LogicalKeyboardKey.end): () => _focusEdge(true),
      },
      child: FocusTraversalGroup(child: list),
    );
  }
}

class _AeroMenuRule extends StatelessWidget {
  const _AeroMenuRule();

  @override
  Widget build(BuildContext context) {
    final c = AeroTheme.of(context).colors;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: SizedBox(height: 1, child: ColoredBox(color: c.border)),
      ),
    );
  }
}

class _AeroMenuRow extends StatefulWidget {
  const _AeroMenuRow({
    super.key,
    required this.item,
    required this.focusNode,
    required this.autofocus,
    required this.highlighted,
    required this.reserveCheck,
    required this.onActivate,
  });

  final AeroMenuItem<dynamic> item;
  final FocusNode focusNode;
  final bool autofocus;
  final bool highlighted;
  final bool reserveCheck;
  final VoidCallback onActivate;

  @override
  State<_AeroMenuRow> createState() => _AeroMenuRowState();
}

class _AeroMenuRowState extends State<_AeroMenuRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final item = widget.item;
    final enabled = item.enabled;
    final color = item.destructive ? c.destructive : c.foreground;
    final lit = enabled && (widget.highlighted || _focused);
    final textStyle = theme.typography.textStyle(color: color, size: AeroTextSize.base);

    Widget row = Row(
      spacing: 10,
      children: [
        if (widget.reserveCheck)
          SizedBox.square(
            dimension: 18,
            child: item.selected ? CustomPaint(painter: AeroCheckmarkPainter(color: color)) : null,
          ),
        Expanded(child: Text(item.label, style: textStyle)),
        if (item.icon != null) IconTheme.merge(data: IconThemeData(color: color, size: 20), child: item.icon!),
      ],
    );

    row = AnimatedContainer(
      duration: aeroReduceMotion(context) || widget.highlighted ? Duration.zero : theme.motion.fast,
      constraints: BoxConstraints(minHeight: math.max(theme.minTouchTarget, 44)),
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: lit ? c.foreground.withValues(alpha: 0.09) : c.foreground.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(theme.radii.lg),
        border: _focused && enabled
            ? Border.all(color: c.accent, width: 2)
            : null,
      ),
      child: row,
    );
    if (!enabled) row = Opacity(opacity: 0.4, child: row);

    row = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus && enabled,
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onActivate();
          return null;
        }),
      },
      child: row,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: item.selected,
      label: item.semanticLabel ?? item.label,
      onTap: enabled ? widget.onActivate : null,
      child: ExcludeSemantics(child: row),
    );
  }
}

/// Draws a checkmark. Menus mark the selected item with it.
class AeroCheckmarkPainter extends CustomPainter {
  const AeroCheckmarkPainter({required this.color, this.strokeWidth = 2.2});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.54)
      ..lineTo(size.width * 0.40, size.height * 0.76)
      ..lineTo(size.width * 0.84, size.height * 0.26);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(AeroCheckmarkPainter old) => old.color != color || old.strokeWidth != strokeWidth;
}

// ── Dropdown ──────────────────────────────────────────────────────────────

/// How an [AeroDropdown]'s trigger looks.
enum AeroDropdownVariant {
  /// A bordered field, full width in forms.
  field,

  /// A compact capsule, for toolbars and sort controls.
  button,
}

/// A trigger that shows the current value and opens a menu of [items] to
/// change it; the selected item gets a checkmark.
///
/// ```dart
/// AeroDropdown<String>(
///   label: 'Sort by',
///   value: sort,
///   items: const [
///     AeroMenuItem(label: 'Price', value: 'price'),
///     AeroMenuItem(label: 'Departure', value: 'departure'),
///   ],
///   onChanged: (v) => setState(() => sort = v),
/// )
/// ```
///
/// A null [onChanged] disables it. Announced as a button with the label,
/// the current value and whether the menu is expanded.
class AeroDropdown<T> extends StatefulWidget {
  const AeroDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select',
    this.variant = AeroDropdownVariant.field,
    this.leading,
    this.glass = true,
    this.className,
    this.style,
  });

  final T? value;
  final List<AeroMenuEntry<T>> items;
  final ValueChanged<T>? onChanged;

  /// Names the control for screen readers; the `button` variant also shows
  /// it before the value.
  final String? label;

  /// Shown while no item matches [value].
  final String placeholder;
  final AeroDropdownVariant variant;
  final Widget? leading;

  /// Draw the menu on glass.
  final bool glass;

  /// Utility classes over the trigger's defaults.
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroDropdown<T>> createState() => _AeroDropdownState<T>();
}

class _AeroDropdownState<T> extends State<AeroDropdown<T>> {
  bool _open = false;

  AeroMenuItem<T>? get _current {
    for (final e in widget.items) {
      if (e is AeroMenuItem<T> && e.value == widget.value) return e;
    }
    return null;
  }

  Future<void> _show(BuildContext trigger) async {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    setState(() => _open = true);
    final box = trigger.findRenderObject() as RenderBox?;
    await showAeroMenu<T>(
      context: context,
      anchor: trigger,
      placement: AeroPlacement.below,
      glass: widget.glass,
      minWidth: math.max(200, box?.size.width ?? 0),
      maxWidth: math.max(280, box?.size.width ?? 0),
      semanticLabel: widget.label,
      items: [
        for (final e in widget.items)
          if (e is AeroMenuItem<T>)
            e.copyWith(
              selected: e.value == widget.value,
              onSelected: () {
                e.onSelected?.call();
                final v = e.value;
                if (v is T) onChanged(v);
              },
            )
          else
            e,
      ],
    );
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final enabled = widget.onChanged != null;
    final field = widget.variant == AeroDropdownVariant.field;
    final current = _current;
    final text = current?.label ?? widget.placeholder;

    return MergeSemantics(
      child: Semantics(
        expanded: _open,
        value: current?.label,
        child: Builder(
          builder: (trigger) => AeroPressable(
            onPressed: enabled ? () => _show(trigger) : null,
            semanticLabel: widget.label ?? widget.placeholder,
            focusRadius: BorderRadius.circular(field ? theme.radii.xl : 999),
            scale: field ? 0.99 : null,
            child: Builder(builder: (context) {
              final s = resolveAeroStyle(
                context,
                base: field
                    ? const AeroStyle(
                        background: AeroColor.surface,
                        borderWidth: 1,
                        borderColor: AeroColor.border,
                        radius: AeroCorner.token(AeroRadius.xl),
                        padding: AeroInsets.symmetric(horizontal: 14),
                        foreground: AeroColor.foreground,
                        variants: [AeroVariant(AeroCondition.pressed, AeroStyle(background: AeroColor.subtle))],
                      )
                    : const AeroStyle(
                        background: AeroColor.subtle,
                        radius: AeroCorner.token(AeroRadius.full),
                        padding: AeroInsets.symmetric(horizontal: 14),
                        foreground: AeroColor.foreground,
                      ),
                className: widget.className,
                style: widget.style,
                states: AeroInteraction.of(context),
              );
              final c = theme.colors;
              final valueStyle = theme.typography.textStyle(
                color: current == null ? c.muted : c.foreground,
                size: field ? AeroTextSize.base : AeroTextSize.sm,
              );
              final content = ConstrainedBox(
                constraints: BoxConstraints(minHeight: theme.minTouchTarget),
                child: Row(
                  mainAxisSize: field ? MainAxisSize.max : MainAxisSize.min,
                  spacing: 8,
                  children: [
                    ?widget.leading,
                    if (!field && widget.label != null)
                      Text('${widget.label}:', style: valueStyle.copyWith(color: c.muted)),
                    field
                        ? Expanded(child: Text(text, style: valueStyle, maxLines: 1, overflow: TextOverflow.ellipsis))
                        : Flexible(
                            child: Text(text,
                                style: valueStyle.copyWith(fontWeight: theme.typography.strongWeight),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                    SizedBox(
                      width: 10,
                      height: 16,
                      child: CustomPaint(painter: _ChevronsPainter(color: c.muted)),
                    ),
                  ],
                ),
              );
              return Opacity(
                opacity: enabled ? 1 : 0.45,
                child: ExcludeSemantics(child: buildAeroBox(context, s, child: content)),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// The up-and-down chevrons of a pop-up button.
class _ChevronsPainter extends CustomPainter {
  _ChevronsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawPath(Path()..moveTo(w * 0.1, h * 0.38)..lineTo(w * 0.5, h * 0.12)..lineTo(w * 0.9, h * 0.38), p);
    canvas.drawPath(Path()..moveTo(w * 0.1, h * 0.62)..lineTo(w * 0.5, h * 0.88)..lineTo(w * 0.9, h * 0.62), p);
  }

  @override
  bool shouldRepaint(_ChevronsPainter old) => old.color != color;
}
