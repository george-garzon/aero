// AeroToolbar: a floating glass bar of actions for the current screen.
//
// Installed by `aero add toolbar` (also installs `tooltip`). Yours to edit.

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'tooltip.dart';

/// The color an [AeroToolbarAction] is drawn in.
enum AeroToolbarTone {
  /// The theme's foreground.
  normal,

  /// The one action you want people to find first.
  accent,

  /// Deletes or discards something.
  destructive,
}

/// One action in an [AeroToolbar].
class AeroToolbarAction {
  const AeroToolbarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tone = AeroToolbarTone.normal,
    this.activeIcon,
    this.toggled,
    this.haptic = AeroHaptic.none,
  });

  /// Usually an `Icon`; drawn at 24 in the color of [tone].
  final Widget icon;

  /// Read by screen readers and shown as the tooltip, or under the icon when
  /// the bar's `showLabels` is on.
  final String label;

  /// `null` disables the action.
  final VoidCallback? onPressed;
  final AeroToolbarTone tone;

  /// Fades in over [icon] while [toggled] is true. Without it, a toggled
  /// action gets a soft fill behind its icon instead.
  final Widget? activeIcon;

  /// On/off state, announced as a toggle. Leave `null` for plain actions.
  final bool? toggled;
  final AeroHaptic haptic;
}

/// A floating glass bar of one to six actions on the current screen, such as
/// reorder, pause, add and delete.
///
/// Put it in a `Stack` over your content so the page shows through the glass,
/// and pad scrolling content by [AeroToolbar.heightOf] so the last item can
/// scroll clear of the bar. For moving between destinations use `AeroNavBar`.
///
/// ```dart
/// AeroToolbar(
///   semanticLabel: 'Session',
///   actions: [
///     AeroToolbarAction(
///       icon: const Icon(Icons.pause_rounded),
///       activeIcon: const Icon(Icons.play_arrow_rounded),
///       toggled: paused,
///       label: 'Pause',
///       onPressed: () => setState(() => paused = !paused),
///     ),
///     AeroToolbarAction(
///       icon: const Icon(Icons.add_rounded),
///       label: 'Add',
///       tone: AeroToolbarTone.accent,
///       onPressed: add,
///     ),
///   ],
/// )
/// ```
///
/// Left and right arrow keys move focus between the enabled actions. Icon-only
/// actions show their label as a tooltip on long-press, hover or keyboard
/// focus.
class AeroToolbar extends StatefulWidget {
  const AeroToolbar({
    super.key,
    required this.actions,
    this.showLabels = false,
    this.safeArea = true,
    this.semanticLabel,
    this.className,
    this.boxStyle,
  }) : assert(actions.length >= 1 && actions.length <= 6, 'AeroToolbar needs one to six actions.');

  final List<AeroToolbarAction> actions;

  /// Shows each label under its icon.
  final bool showLabels;

  /// Keeps the bar above the home indicator. Turn it off when a parent
  /// already applies the safe area.
  final bool safeArea;

  /// Names the group for screen readers ("Session").
  final String? semanticLabel;

  /// Utility classes over the bar's container. Defaults to
  /// `glass rounded-2xl px-1`; `bg-*` tints the glass.
  final String? className;

  /// A typed style applied after [className].
  final AeroStyle? boxStyle;

  /// Bar height without the space around it.
  static const double barHeight = 60;

  static double _bottomGap(BuildContext context, bool safeArea) =>
      safeArea ? math.max(MediaQuery.paddingOf(context).bottom, 12) : 12;

  /// How much of the bottom edge the bar covers, safe area included. Pad
  /// scrolling content by this much. Pass the same [safeArea] as the bar.
  static double heightOf(BuildContext context, {bool safeArea = true}) =>
      barHeight + 8 + _bottomGap(context, safeArea);

  @override
  State<AeroToolbar> createState() => _AeroToolbarState();
}

class _AeroToolbarState extends State<AeroToolbar> {
  final List<FocusNode> _nodes = [];

  @override
  void initState() {
    super.initState();
    _syncNodes();
  }

  @override
  void didUpdateWidget(AeroToolbar old) {
    super.didUpdateWidget(old);
    _syncNodes();
  }

  void _syncNodes() {
    while (_nodes.length < widget.actions.length) {
      _nodes.add(FocusNode(debugLabel: 'AeroToolbar action ${_nodes.length}'));
    }
    // Removed actions still hold their node until this frame is built.
    while (_nodes.length > widget.actions.length) {
      final node = _nodes.removeLast();
      WidgetsBinding.instance.addPostFrameCallback((_) => node.dispose());
    }
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  /// Arrow keys move to the next enabled action and stop at the ends, so
  /// focus never jumps out of the bar into the page behind it.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final right = event.logicalKey == LogicalKeyboardKey.arrowRight;
    if (!right && event.logicalKey != LogicalKeyboardKey.arrowLeft) return KeyEventResult.ignored;
    final from = _nodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final step = right == (Directionality.of(context) == TextDirection.ltr) ? 1 : -1;
    for (var i = from + step; i >= 0 && i < _nodes.length; i += step) {
      if (widget.actions[i].onPressed != null) {
        _nodes[i].requestFocus();
        break;
      }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    Widget bar = SizedBox(
      height: AeroToolbar.barHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, action) in widget.actions.indexed)
            Expanded(
              child: _ToolbarButton(action: action, node: _nodes[i], showLabel: widget.showLabels),
            ),
        ],
      ),
    );

    bar = Focus(canRequestFocus: false, skipTraversal: true, onKeyEvent: _onKey, child: bar);

    // Bars keep their size: labels grow with the text setting up to 1.3×.
    bar = MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: bar);

    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        glass: AeroGlassMaterial.regular,
        radius: AeroCorner.token(AeroRadius.xl2),
        padding: AeroInsets.symmetric(horizontal: 4),
      ),
      className: widget.className,
      style: widget.boxStyle,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, AeroToolbar._bottomGap(context, widget.safeArea)),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: buildAeroBox(context, s, child: bar),
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({required this.action, required this.node, required this.showLabel});

  final AeroToolbarAction action;
  final FocusNode node;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = action.onPressed != null;
    final button = AeroTooltip(
      message: action.label,
      enabled: !showLabel,
      child: AeroPressable(
        onPressed: action.onPressed,
        haptic: action.haptic,
        focusNode: node,
        isButton: false,
        scale: 0.9,
        // The bar clips to its shape, so the ring is drawn inside instead.
        showFocusRing: false,
        child: _ToolbarFace(action: action, showLabel: showLabel),
      ),
    );
    // One node per action: the tooltip and visible label repeat [label].
    return ListenableBuilder(
      listenable: node,
      builder: (context, child) => Semantics(
        container: true,
        button: true,
        enabled: enabled,
        focusable: enabled,
        // Setting `focused` at all marks a node focusable.
        focused: enabled ? node.hasFocus : null,
        toggled: action.toggled,
        label: action.label,
        onTap: !enabled
            ? null
            : () {
                aeroHaptic(context, action.haptic);
                action.onPressed!();
              },
        child: child,
      ),
      child: ExcludeSemantics(child: button),
    );
  }
}

/// The icon, its label, and the fill behind them for hover, focus and toggle.
class _ToolbarFace extends StatelessWidget {
  const _ToolbarFace({required this.action, required this.showLabel});

  final AeroToolbarAction action;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final states = AeroInteraction.of(context);
    final color = switch (action.tone) {
      AeroToolbarTone.normal => c.foreground,
      AeroToolbarTone.accent => c.accent,
      AeroToolbarTone.destructive => c.destructive,
    };
    final filled = action.toggled == true && action.activeIcon == null;
    final wash = filled
        ? 0.12
        : states.contains(AeroState.pressed) || states.contains(AeroState.hovered)
        ? 0.06
        : 0.0;

    return Opacity(
      opacity: action.onPressed == null ? 0.4 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: wash),
            borderRadius: BorderRadius.circular(theme.radii.lg),
            border: states.contains(AeroState.focused) ? Border.all(color: c.accent, width: 2) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              IconTheme.merge(
                data: IconThemeData(color: color, size: 24),
                child: _CrossfadeIcon(
                  icon: action.icon,
                  activeIcon: action.activeIcon,
                  active: action.toggled == true,
                ),
              ),
              if (showLabel)
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography
                      .textStyle(color: color, size: AeroTextSize.xs)
                      .copyWith(fontSize: 11, fontWeight: FontWeight.w500),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and scales between two icons on a spring; swaps at once under
/// reduced motion.
class _CrossfadeIcon extends StatefulWidget {
  const _CrossfadeIcon({required this.icon, required this.activeIcon, required this.active});

  final Widget icon;
  final Widget? activeIcon;
  final bool active;

  @override
  State<_CrossfadeIcon> createState() => _CrossfadeIconState();
}

class _CrossfadeIconState extends State<_CrossfadeIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _t;

  // Not lazy: without an active icon, dispose would be the first to touch it.
  @override
  void initState() {
    super.initState();
    _t = AnimationController.unbounded(vsync: this, value: widget.active ? 1 : 0);
  }

  @override
  void didUpdateWidget(_CrossfadeIcon old) {
    super.didUpdateWidget(old);
    if (old.active == widget.active) return;
    final target = widget.active ? 1.0 : 0.0;
    if (aeroReduceMotion(context)) {
      _t.value = target;
    } else {
      _t.springTo(target, AeroTheme.of(context).motion.snappy, velocity: _t.velocity);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Widget _layer(double t, Widget icon) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Transform.scale(scale: 0.6 + 0.4 * t, child: icon),
  );

  @override
  Widget build(BuildContext context) {
    final active = widget.activeIcon;
    if (active == null) return widget.icon;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [_layer(1 - _t.value, widget.icon), _layer(_t.value, active)],
      ),
    );
  }
}
