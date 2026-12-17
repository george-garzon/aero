// AeroAccordion, AeroCollapsible and AeroExpandableCard: content that opens
// in place on a spring.
//
// Installed by `aero add accordion`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'card.dart';

/// Whether one or several accordion items can be open at once.
enum AeroAccordionType {
  /// Opening an item closes the one that was open.
  single,

  /// Items open and close independently.
  multiple,
}

/// One item of an [AeroAccordion].
class AeroAccordionItem<T> {
  const AeroAccordionItem({
    required this.value,
    required this.title,
    required this.child,
    this.subtitle,
    this.enabled = true,
  });

  /// Identifies the item in the accordion's `value` set.
  final T value;
  final String title;
  final String? subtitle;

  /// The content revealed when the item is open.
  final Widget child;
  final bool enabled;
}

/// A stack of headers that each open to reveal their content.
///
/// The open items are a `Set<T>` you own, like any Aero control:
///
/// ```dart
/// AeroAccordion<String>(
///   value: open,
///   onChanged: (v) => setState(() => open = v),
///   items: const [
///     AeroAccordionItem(value: 'bags', title: 'How many bags can I bring?', child: Text('One cabin bag and one personal item.')),
///     AeroAccordionItem(value: 'seat', title: 'Can I change my seat?', child: Text('Yes, until check-in closes.')),
///   ],
/// )
/// ```
///
/// Headers are announced as buttons with an expanded or collapsed state;
/// Enter and Space toggle them. The body grows on a spring that keeps its
/// velocity when you tap again mid-flight, its content fades in, and the
/// chevron turns with it. Under reduced motion items open and close at once.
class AeroAccordion<T> extends StatelessWidget {
  const AeroAccordion({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.type = AeroAccordionType.single,
    this.collapsible = true,
    this.dividers = true,
    this.haptic = AeroHaptic.none,
    this.className,
    this.style,
  });

  final List<AeroAccordionItem<T>> items;

  /// The values of the open items.
  final Set<T> value;

  /// Called with the new set of open items. `null` disables the accordion.
  final ValueChanged<Set<T>>? onChanged;
  final AeroAccordionType type;

  /// With [AeroAccordionType.single]: whether tapping the open item closes
  /// it. When false, one item always stays open.
  final bool collapsible;

  /// Hairlines between items.
  final bool dividers;
  final AeroHaptic haptic;

  /// Utility classes for the container (no defaults: add `bg-surface
  /// rounded-2xl px-4` to put it on a card).
  final String? className;
  final AeroStyle? style;

  void _toggle(T v) {
    final open = value.contains(v);
    final Set<T> next;
    if (type == AeroAccordionType.single) {
      next = open ? (collapsible ? <T>{} : {v}) : {v};
    } else {
      next = {...value};
      open ? next.remove(v) : next.add(v);
    }
    onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final s = resolveAeroStyle(context, className: className, style: style);
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (i > 0 && dividers) {
        children.add(ExcludeSemantics(
          child: Container(height: hairline, color: theme.colors.border),
        ));
      }
      children.add(_AccordionTile(
        key: ValueKey<Object?>(item.value),
        item: item,
        open: value.contains(item.value),
        haptic: haptic,
        onToggle: onChanged != null && item.enabled ? () => _toggle(item.value) : null,
      ));
    }
    return buildAeroBox(
      context,
      s,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _AccordionTile extends StatefulWidget {
  const _AccordionTile({super.key, required this.item, required this.open, required this.onToggle, required this.haptic});

  final AeroAccordionItem<Object?> item;
  final bool open;
  final VoidCallback? onToggle;
  final AeroHaptic haptic;

  @override
  State<_AccordionTile> createState() => _AccordionTileState();
}

class _AccordionTileState extends State<_AccordionTile> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.open ? 1 : 0);

  @override
  void didUpdateWidget(_AccordionTile old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _springOpen(context, _t, widget.open, AeroTheme.of(context).motion.smooth);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final item = widget.item;
    final enabled = widget.onToggle != null;
    final header = AeroPressable(
      onPressed: widget.onToggle,
      scale: 1,
      haptic: widget.haptic,
      focusRadius: BorderRadius.circular(theme.radii.md),
      child: Semantics(
        expanded: widget.open,
        child: Builder(builder: (context) {
          final pressed = AeroInteraction.of(context).contains(AeroState.pressed);
          return Opacity(
            opacity: !enabled ? 0.45 : (pressed ? 0.6 : 1),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: theme.minTouchTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            item.title,
                            style: theme.typography
                                .textStyle(color: c.foreground)
                                .copyWith(fontWeight: theme.typography.strongWeight),
                          ),
                          if (item.subtitle != null)
                            Text(item.subtitle!, style: theme.typography.textStyle(size: AeroTextSize.sm, color: c.muted)),
                        ],
                      ),
                    ),
                    _TurningChevron(turn: _t, color: c.muted),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        _CollapsibleBody(
          progress: _t,
          open: widget.open,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: DefaultTextStyle.merge(
              style: theme.typography.textStyle(size: AeroTextSize.sm, color: c.muted),
              child: item.child,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows or hides [child] by growing its height on a spring.
///
/// The bare building block behind [AeroAccordion] and [AeroExpandableCard]:
/// no header, no styling. Drive [open] from anything.
///
/// ```dart
/// AeroCollapsible(
///   open: showDetails,
///   child: const FareRules(),
/// )
/// ```
///
/// The height follows a spring from wherever it is, so toggling quickly
/// reverses smoothly. Content fades in as it opens and is hidden from
/// screen readers and focus while closed or closing. Under reduced motion
/// it opens and closes at once.
class AeroCollapsible extends StatefulWidget {
  const AeroCollapsible({
    super.key,
    required this.open,
    required this.child,
    this.spring,
    this.fade = true,
    this.maintainState = true,
  });

  final bool open;
  final Widget child;

  /// Defaults to the theme's `motion.smooth`.
  final SpringDescription? spring;

  /// Fade the content with the height.
  final bool fade;

  /// Keep the child's state while closed (it is not painted, laid out at
  /// zero height, and its tickers are paused).
  final bool maintainState;

  @override
  State<AeroCollapsible> createState() => _AeroCollapsibleState();
}

class _AeroCollapsibleState extends State<AeroCollapsible> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.open ? 1 : 0);

  @override
  void didUpdateWidget(AeroCollapsible old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) {
      _springOpen(context, _t, widget.open, widget.spring ?? AeroTheme.of(context).motion.smooth);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CollapsibleBody(
        progress: _t,
        open: widget.open,
        fade: widget.fade,
        maintainState: widget.maintainState,
        child: widget.child,
      );
}

/// A card whose header opens to reveal more detail.
///
/// Tap the header (or press Enter/Space when it has focus) to expand. The
/// card grows on a bouncy spring, the detail fades in a beat behind the
/// height, and the chevron turns. Interrupting reverses from where it is.
///
/// ```dart
/// AeroExpandableCard(
///   header: const FlightSummary(),
///   child: const FlightDetails(),
/// )
/// ```
///
/// Uncontrolled by default; pass [expanded] and [onExpandedChanged] to own
/// the state. Under reduced motion it opens and closes at once.
class AeroExpandableCard extends StatefulWidget {
  const AeroExpandableCard({
    super.key,
    required this.header,
    required this.child,
    this.expanded,
    this.initiallyExpanded = false,
    this.onExpandedChanged,
    this.variant = AeroCardVariant.elevated,
    this.enabled = true,
    this.haptic = AeroHaptic.none,
    this.semanticLabel,
    this.className,
    this.style,
  });

  /// Always visible. Tapping it toggles the card.
  final Widget header;

  /// The detail shown when expanded.
  final Widget child;

  /// Controlled state. Leave `null` to let the card keep its own.
  final bool? expanded;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpandedChanged;

  /// Uses [AeroCard]'s surfaces: elevated, outlined, filled or glass.
  final AeroCardVariant variant;
  final bool enabled;
  final AeroHaptic haptic;

  /// Read for the header instead of its text.
  final String? semanticLabel;

  /// Utility classes for the card (`rounded-3xl` by default).
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroExpandableCard> createState() => _AeroExpandableCardState();
}

class _AeroExpandableCardState extends State<AeroExpandableCard> with SingleTickerProviderStateMixin {
  late bool _own = widget.initiallyExpanded;
  bool get _open => widget.expanded ?? _own;
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: _open ? 1 : 0);

  @override
  void didUpdateWidget(AeroExpandableCard old) {
    super.didUpdateWidget(old);
    final was = old.expanded ?? _own;
    if (was != _open) _animate();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _animate() => _springOpen(context, _t, _open, AeroTheme.of(context).motion.bouncy);

  void _toggle() {
    final next = !_open;
    if (widget.expanded == null) {
      setState(() => _own = next);
      _animate();
    }
    widget.onExpandedChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        radius: AeroCorner.token(AeroRadius.xl2),
        foreground: AeroColor.foreground,
        clip: true,
      ).merge(AeroCard.variantStyle(widget.variant)),
      className: widget.className,
      style: widget.style,
    );
    final glass = widget.variant == AeroCardVariant.glass || s.glass != null;
    final radius = s.radius?.resolve(theme.radii) ?? theme.radii.xl2;

    final header = AeroPressable(
      onPressed: widget.enabled ? _toggle : null,
      scale: 1,
      showFocusRing: false,
      haptic: widget.haptic,
      semanticLabel: widget.semanticLabel,
      child: Semantics(
        expanded: _open,
        child: Builder(builder: (context) {
          final states = AeroInteraction.of(context);
          final pressed = states.contains(AeroState.pressed);
          final focused = states.contains(AeroState.focused);
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: focused ? Border.all(color: c.accent, width: 2) : null,
            ),
            child: ColoredBox(
              color: pressed ? c.foreground.withValues(alpha: 0.05) : const Color(0x00000000),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: theme.minTouchTarget),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 14, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: widget.semanticLabel != null ? ExcludeSemantics(child: widget.header) : widget.header,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _TurningChevron(
                          turn: _t,
                          color: glass ? c.foreground.withValues(alpha: 0.78) : c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );

    final body = _CollapsibleBody(
      progress: _t,
      open: _open,
      // The detail trails the height a little, so it never shows clipped mid-line.
      fadeCurve: const Interval(0.35, 1),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        child: widget.child,
      ),
    );

    return Opacity(
      opacity: widget.enabled ? 1 : 0.45,
      child: buildAeroBox(
        context,
        s.merge(const AeroStyle(padding: AeroInsets.all(0))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [header, body],
        ),
      ),
    );
  }
}

// ── Shared plumbing ────────────────────────────────────────────────────────

/// Springs [c] to 1 (open) or 0 (closed) from its current value and
/// velocity; jumps under reduced motion.
void _springOpen(BuildContext context, AnimationController c, bool open, SpringDescription spring) {
  final target = open ? 1.0 : 0.0;
  if (aeroReduceMotion(context)) {
    c.value = target;
    return;
  }
  c.springTo(target, spring, velocity: c.velocity);
}

/// Clips [child] to `progress` of its height (allowing a little overshoot
/// for springy motion) and fades it. While not [open], the child is hidden
/// from semantics and focus; once fully closed it is offstage.
class _CollapsibleBody extends StatelessWidget {
  const _CollapsibleBody({
    required this.progress,
    required this.open,
    required this.child,
    this.fade = true,
    this.maintainState = true,
    this.fadeCurve = Curves.linear,
  });

  final AnimationController progress;
  final bool open;
  final Widget child;
  final bool fade;
  final bool maintainState;
  final Curve fadeCurve;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final v = progress.value;
        final closed = !open && v <= 0.001;
        if (closed && !maintainState) return const SizedBox(width: double.infinity);
        final t = v.clamp(0.0, 1.0);
        Widget out = child!;
        if (fade) out = Opacity(opacity: fadeCurve.transform(t), child: out);
        out = Transform.translate(offset: Offset(0, -8 * (1 - t)), child: out);
        return Offstage(
          offstage: closed,
          child: TickerMode(
            enabled: !closed,
            child: ExcludeFocus(
              excluding: !open,
              child: ExcludeSemantics(
                excluding: !open,
                child: ClipRect(
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    heightFactor: math.max(0, math.min(v, 1.12)),
                    child: out,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A down-pointing chevron that turns to point up as [turn] goes 0 → 1.
class _TurningChevron extends StatelessWidget {
  const _TurningChevron({required this.turn, required this.color});

  final Animation<double> turn;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: turn,
        builder: (context, _) => Transform.rotate(
          angle: turn.value.clamp(0.0, 1.0) * math.pi,
          child: SizedBox.square(dimension: 20, child: CustomPaint(painter: _DownChevronPainter(color))),
        ),
      ),
    );
  }
}

class _DownChevronPainter extends CustomPainter {
  _DownChevronPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.25, h * 0.38)
      ..lineTo(w * 0.5, h * 0.63)
      ..lineTo(w * 0.75, h * 0.38);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_DownChevronPainter old) => old.color != color;
}
