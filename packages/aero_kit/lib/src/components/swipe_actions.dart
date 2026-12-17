// AeroSwipeActions: swipe a row sideways to reveal actions behind it.
//
// Installed by `aero add swipe-actions`. Yours to edit.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Which edge of the row a set of actions lives on. Follows text direction:
/// in left-to-right layouts `leading` is the left edge.
enum AeroSwipeSide { leading, trailing }

/// The color of a swipe action.
enum AeroSwipeActionTone {
  /// Muted gray, for secondary actions ("More").
  neutral,

  /// The accent color ("Pin", "Mark read").
  accent,

  /// The destructive color ("Delete").
  destructive,
}

/// One action revealed behind an [AeroSwipeActions] row.
class AeroSwipeAction {
  const AeroSwipeAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = AeroSwipeActionTone.neutral,
    this.semanticLabel,
    this.className,
    this.style,
  });

  /// Short text under the icon. Also the screen-reader action name.
  final String label;
  final VoidCallback onPressed;

  /// Usually an icon, drawn in the action's foreground color.
  final Widget? icon;
  final AeroSwipeActionTone tone;

  /// Read instead of [label] in the screen-reader actions menu.
  final String? semanticLabel;

  /// Utility classes for the action (`bg-*` and `text-*` override the tone).
  final String? className;
  final AeroStyle? style;
}

/// Opens and closes one [AeroSwipeActions] row from code.
///
/// ```dart
/// final swipe = AeroSwipeController();
/// AeroSwipeActions(controller: swipe, trailing: [...], child: row);
/// swipe.open(AeroSwipeSide.trailing);
/// ```
///
/// Listeners are told when the open side changes.
class AeroSwipeController extends ChangeNotifier {
  _AeroSwipeActionsState? _state;
  AeroSwipeSide? _openSide;

  /// The side whose actions are showing, or `null` when closed.
  AeroSwipeSide? get openSide => _openSide;
  bool get isOpen => _openSide != null;

  /// Slides the row to show [side]'s actions. Does nothing if that side has none.
  void open(AeroSwipeSide side) => _state?._openTo(side);

  /// Slides the row closed.
  void close() => _state?._close();

  void _update(AeroSwipeSide? side) {
    if (side == _openSide) return;
    _openSide = side;
    notifyListeners();
  }
}

/// Keeps at most one [AeroSwipeActions] row open among its descendants.
///
/// Rows that are not inside a group share one app-wide group, so by default
/// opening (or starting to swipe) a row closes whichever row was open. Wrap
/// a part of the screen in its own group to keep it independent.
class AeroSwipeGroup extends StatefulWidget {
  const AeroSwipeGroup({super.key, required this.child});

  final Widget child;

  @override
  State<AeroSwipeGroup> createState() => _AeroSwipeGroupState();
}

class _AeroSwipeGroupState extends State<AeroSwipeGroup> {
  final _SwipeRegistry _registry = _SwipeRegistry();

  @override
  Widget build(BuildContext context) => _SwipeGroupScope(registry: _registry, child: widget.child);
}

class _SwipeGroupScope extends InheritedWidget {
  const _SwipeGroupScope({required this.registry, required super.child});

  final _SwipeRegistry registry;

  @override
  bool updateShouldNotify(_SwipeGroupScope old) => old.registry != registry;
}

class _SwipeRegistry {
  static final _SwipeRegistry global = _SwipeRegistry();

  _AeroSwipeActionsState? _active;

  void claim(_AeroSwipeActionsState s) {
    final previous = _active;
    _active = s;
    if (previous != null && previous != s && previous.mounted) previous._close();
  }

  void release(_AeroSwipeActionsState s) {
    if (_active == s) _active = null;
  }
}

/// Wraps a row so swiping it sideways reveals actions behind it.
///
/// ```dart
/// AeroSwipeActions(
///   leading: [
///     AeroSwipeAction(label: 'Pin', icon: Icon(Icons.push_pin), tone: AeroSwipeActionTone.accent, onPressed: pin),
///   ],
///   trailing: [
///     AeroSwipeAction(label: 'Delete', icon: Icon(Icons.delete), tone: AeroSwipeActionTone.destructive, onPressed: delete),
///     AeroSwipeAction(label: 'More', icon: Icon(Icons.more_horiz), onPressed: more),
///   ],
///   child: AeroListTile(title: 'Lisbon → Tokyo', onPressed: open),
/// )
/// ```
///
/// **Gesture.** The row follows the finger. Past the actions' width it
/// either keeps following (with [fullSwipe]) or resists like a rubber band.
/// On release it springs open or closed, taking the fling's velocity into
/// account; grabbing it mid-flight catches it where it is. Tapping the open
/// row, tapping outside it, or scrolling the list closes it.
///
/// **Full swipe.** The first action in each list sits at the outer edge
/// and is the primary one. With [fullSwipe], dragging far enough stretches it
/// across the row with a [haptic] tick; letting go there slides the row out
/// and runs it. If the row is still there afterwards it springs back closed,
/// so remove it in `onPressed` for a delete.
///
/// **One open at a time.** Opening a row closes the last one opened in the
/// same [AeroSwipeGroup] (or the app-wide group if there is none).
///
/// **Accessibility.** The actions are exposed as custom screen-reader
/// actions on the row, merged with the child's own semantics. With keyboard
/// focus anywhere in the row, the Left and Right arrow keys open the actions
/// on the side they would reveal when swiping that way and move focus to the
/// primary action; Tab moves between the actions, and Escape closes the row
/// and returns focus. If nothing in [child] can take focus, set [focusable]
/// so keyboard users can reach the row.
///
/// **Reduced motion.** The row opens, closes and snaps without springs, and
/// never stretches past the actions with rubber-banding.
///
/// The child slides over a `bg-surface` box (it must be opaque to hide the
/// actions); pass `className: 'bg-background'` for rows straight on the page.
class AeroSwipeActions extends StatefulWidget {
  const AeroSwipeActions({
    super.key,
    required this.child,
    this.leading = const [],
    this.trailing = const [],
    this.fullSwipe = true,
    this.actionExtent = 76,
    this.enabled = true,
    this.haptic = AeroHaptic.medium,
    this.controller,
    this.onOpenChanged,
    this.focusable = false,
    this.className,
    this.style,
  });

  /// The row content.
  final Widget child;

  /// Actions revealed at the leading edge (swipe toward the trailing edge).
  /// The first is the primary action and sits at the outer edge.
  final List<AeroSwipeAction> leading;

  /// Actions revealed at the trailing edge (swipe toward the leading edge).
  /// The first is the primary action and sits at the outer edge.
  final List<AeroSwipeAction> trailing;

  /// Whether a long swipe runs the primary action of that side.
  final bool fullSwipe;

  /// Width of each action. Never less than the theme's touch target.
  final double actionExtent;
  final bool enabled;

  /// Played when a full swipe arms the primary action.
  final AeroHaptic haptic;
  final AeroSwipeController? controller;

  /// Called when the row settles open on a side, or closed (`null`).
  final ValueChanged<AeroSwipeSide?>? onOpenChanged;

  /// Adds a keyboard focus stop for the row itself. Use it when [child] has
  /// nothing focusable.
  final bool focusable;

  /// Utility classes for the sliding surface (`bg-surface` by default).
  final String? className;
  final AeroStyle? style;

  @override
  State<AeroSwipeActions> createState() => _AeroSwipeActionsState();
}

class _AeroSwipeActionsState extends State<AeroSwipeActions> with TickerProviderStateMixin {
  /// Offset of the child in logical units: positive reveals [leading].
  late final AnimationController _x = AnimationController.unbounded(vsync: this);

  /// 0 → 1 as the primary action stretches across the row on a full swipe.
  late final AnimationController _arm = AnimationController.unbounded(vsync: this);

  final FocusNode _focus = FocusNode(debugLabel: 'AeroSwipeActions');
  final List<FocusNode> _leadingNodes = [];
  final List<FocusNode> _trailingNodes = [];
  FocusNode? _returnFocus;

  late final _keyReveal = _CallbackAction<_RevealIntent>(_canReveal, _reveal);
  late final _keyDismiss = _CallbackAction<_DismissIntent>((_) => _openSide != null, (_) => _dismissFromKeyboard());

  double _width = 0;
  double _raw = 0;
  bool _dragging = false;
  bool _armed = false;
  bool _firing = false;
  bool _fired = false;
  AeroSwipeSide? _openSide;
  _SwipeRegistry? _registry;
  ScrollPosition? _scroll;

  bool get _reduce => aeroReduceMotion(context);

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _focus.addListener(_onFocusNode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = context.dependOnInheritedWidgetOfExactType<_SwipeGroupScope>()?.registry ?? _SwipeRegistry.global;
    if (registry != _registry) {
      _registry?.release(this);
      _registry = registry;
      if (_openSide != null) registry.claim(this);
    }
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll != _scroll) {
      _scroll?.isScrollingNotifier.removeListener(_onScroll);
      _scroll = scroll;
      _scroll?.isScrollingNotifier.addListener(_onScroll);
    }
  }

  @override
  void didUpdateWidget(AeroSwipeActions old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._state == this) old.controller!._state = null;
      widget.controller?._state = this;
      widget.controller?._update(_openSide);
    }
    final side = _openSide;
    if (!widget.enabled || (side != null && _actions(side).isEmpty)) {
      _close();
    } else if (side != null && !_dragging && !_firing && !_x.isAnimating) {
      // The actions may have changed width: settle on the new extent.
      final target = _target(side);
      if (_x.value != target) _x.value = target;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller!._state = null;
    _registry?.release(this);
    _scroll?.isScrollingNotifier.removeListener(_onScroll);
    _x.dispose();
    _arm.dispose();
    _focus.dispose();
    for (final n in [..._leadingNodes, ..._trailingNodes]) {
      n.dispose();
    }
    super.dispose();
  }

  // ── Geometry ─────────────────────────────────────────────────────────────

  List<AeroSwipeAction> _actions(AeroSwipeSide side) =>
      side == AeroSwipeSide.leading ? widget.leading : widget.trailing;

  double get _actionExtent => math.max(widget.actionExtent, AeroTheme.of(context).minTouchTarget);

  double _extent(AeroSwipeSide side) => _actions(side).length * _actionExtent;

  /// The resting offset when [side] is open.
  double _target(AeroSwipeSide side) => side == AeroSwipeSide.leading ? _extent(side) : -_extent(side);

  double get _dim => _width > 0 ? _width : 320;

  /// How far the row must travel before a full swipe arms.
  double _fullSwipeAt(AeroSwipeSide side) =>
      math.min(math.max(_extent(side) + _actionExtent * 0.75, _dim * 0.6), _dim * 0.92);

  static double _rubber(double over, double dim) => (1 - 1 / (over * 0.55 / dim + 1)) * dim;

  static double _unrubber(double shown, double dim) {
    final f = math.min(shown / dim, 0.999);
    return dim / 0.55 * (1 / (1 - f) - 1);
  }

  /// Finger travel → row offset, with resistance past the actions.
  double _shape(double raw) {
    final side = raw >= 0 ? AeroSwipeSide.leading : AeroSwipeSide.trailing;
    if (_actions(side).isEmpty) return 0;
    final sign = raw >= 0 ? 1.0 : -1.0;
    final mag = raw.abs();
    final ext = _extent(side);
    double out;
    if (mag <= ext) {
      out = mag;
    } else if (widget.fullSwipe) {
      out = math.min(mag, _dim);
    } else {
      out = _reduce ? ext : ext + _rubber(mag - ext, _dim);
    }
    return out * sign;
  }

  /// Row offset → finger travel, so a drag can pick up a moving row.
  double _unshape(double v) {
    final side = v >= 0 ? AeroSwipeSide.leading : AeroSwipeSide.trailing;
    final ext = _extent(side);
    final mag = v.abs();
    if (mag <= ext || widget.fullSwipe) return v;
    return (ext + _unrubber(mag - ext, _dim)) * (v >= 0 ? 1 : -1);
  }

  // ── State changes ────────────────────────────────────────────────────────

  void _setOpenSide(AeroSwipeSide? side) {
    if (side != null) _registry?.claim(this);
    if (side == _openSide) return;
    setState(() => _openSide = side);
    if (side == null) _registry?.release(this);
    widget.controller?._update(side);
    widget.onOpenChanged?.call(side);
  }

  void _setArmed(bool armed) {
    if (armed == _armed) return;
    _armed = armed;
    if (armed) aeroHaptic(context, widget.haptic);
    if (_reduce) {
      _arm.value = armed ? 1 : 0;
    } else {
      _arm.springTo(armed ? 1 : 0, AeroTheme.of(context).motion.snappy, velocity: _arm.velocity);
    }
  }

  void _settle(double target, {double velocity = 0}) {
    _setOpenSide(target > 0 ? AeroSwipeSide.leading : target < 0 ? AeroSwipeSide.trailing : null);
    _setArmed(false);
    if (_reduce) {
      _x.value = target;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    _x.springTo(target, target == 0 ? motion.snappy : motion.smooth, velocity: velocity).then((_) {
      // A settled spring stops within a hair of its target; land exactly.
      if (mounted && !_dragging && !_x.isAnimating) _x.value = target;
    });
  }

  void _openTo(AeroSwipeSide side) {
    if (!mounted || !widget.enabled || _firing || _actions(side).isEmpty) return;
    _settle(_target(side), velocity: _x.velocity);
  }

  void _close() {
    if (!mounted || _firing) return;
    if (_openSide == null && _x.value == 0 && !_dragging) return;
    _dragging = false;
    _settle(0, velocity: _x.isAnimating ? _x.velocity : 0);
  }

  void _onScroll() {
    if (_scroll?.isScrollingNotifier.value == true && !_dragging && (_openSide != null || _x.value != 0)) {
      _close();
    }
  }

  // ── Gesture ──────────────────────────────────────────────────────────────

  double get _dir => Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  void _onDragStart(DragStartDetails d) {
    if (_firing) return;
    _x.stop();
    _dragging = true;
    _registry?.claim(this);
    _raw = _unshape(_x.value);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    _raw += d.delta.dx * _dir;
    final v = _shape(_raw);
    _x.value = v;
    final side = v >= 0 ? AeroSwipeSide.leading : AeroSwipeSide.trailing;
    _setArmed(widget.fullSwipe && v != 0 && _actions(side).isNotEmpty && v.abs() >= _fullSwipeAt(side));
  }

  void _onDragEnd(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final v = d.velocity.pixelsPerSecond.dx * _dir;
    final x = _x.value;
    if (_armed) {
      _fire(x >= 0 ? AeroSwipeSide.leading : AeroSwipeSide.trailing, v);
      return;
    }
    final projected = x + v * 0.1;
    var target = 0.0;
    if (x >= 0 && widget.leading.isNotEmpty && projected > _extent(AeroSwipeSide.leading) / 2) {
      target = _target(AeroSwipeSide.leading);
    } else if (x <= 0 && widget.trailing.isNotEmpty && projected < -_extent(AeroSwipeSide.trailing) / 2) {
      target = _target(AeroSwipeSide.trailing);
    }
    _settle(target, velocity: v);
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _onDragEnd(DragEndDetails());
  }

  /// Slides the row out and runs the primary action of [side].
  void _fire(AeroSwipeSide side, double velocity) {
    final action = _actions(side).first;
    _firing = true;
    _fired = false;
    final end = _dim * (side == AeroSwipeSide.leading ? 1 : -1);
    late final VoidCallback watch;

    void done() {
      if (_fired || !mounted) return;
      _fired = true;
      _x.removeListener(watch);
      _x.stop();
      _firing = false;
      action.onPressed();
      // Still here: the action did not remove the row, so bring it back.
      if (mounted) _settle(0);
    }

    if (_reduce) {
      watch = () {};
      _x.value = end;
      done();
      return;
    }
    watch = () {
      if (_x.value.abs() >= _dim * 0.98) done();
    };
    _x.addListener(watch);
    _x.springTo(end, AeroTheme.of(context).motion.snappy, velocity: velocity).whenCompleteOrCancel(done);
  }

  void _runAction(AeroSwipeAction action) {
    final hadFocus = _focus.hasFocus;
    _close();
    action.onPressed();
    if (hadFocus && mounted) _restoreFocus();
  }

  // ── Keyboard ─────────────────────────────────────────────────────────────

  /// The side a swipe toward the physical left (or right) would reveal.
  AeroSwipeSide _sideForKey(bool towardLeft) =>
      (towardLeft == (_dir > 0)) ? AeroSwipeSide.trailing : AeroSwipeSide.leading;

  bool _canReveal(_RevealIntent intent) {
    if (!widget.enabled || _firing) return false;
    final side = _sideForKey(intent.towardLeft);
    return _actions(side).isNotEmpty || (_openSide != null && _openSide != side);
  }

  void _reveal(_RevealIntent intent) {
    final side = _sideForKey(intent.towardLeft);
    if (_openSide != null && _openSide != side) {
      _dismissFromKeyboard();
      return;
    }
    final nodes = side == AeroSwipeSide.leading ? _leadingNodes : _trailingNodes;
    if (_openSide == null) {
      final current = FocusManager.instance.primaryFocus;
      if (current != null && !_leadingNodes.contains(current) && !_trailingNodes.contains(current)) {
        _returnFocus = current;
      }
      _openTo(side);
    }
    // The actions take focus once they are built without ExcludeFocus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _openSide == side && nodes.isNotEmpty) nodes.first.requestFocus();
    });
  }

  void _dismissFromKeyboard() {
    _close();
    _restoreFocus();
  }

  void _restoreFocus() {
    final target = _returnFocus;
    _returnFocus = null;
    if (target != null && target.context != null && target.canRequestFocus) {
      target.requestFocus();
    } else if (widget.focusable) {
      _focus.requestFocus();
    }
  }

  void _onFocusNode() {
    if (!mounted) return;
    // Repaint the row's own focus ring, and close when focus leaves the row.
    if (!_focus.hasFocus && _openSide != null && _returnFocus != null) {
      _returnFocus = null;
      _close();
    }
    setState(() {});
  }

  void _syncNodes(List<FocusNode> nodes, int count, String label) {
    while (nodes.length < count) {
      nodes.add(FocusNode(debugLabel: '$label ${nodes.length}'));
    }
    while (nodes.length > count) {
      nodes.removeLast().dispose();
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    _syncNodes(_leadingNodes, widget.leading.length, 'leading action');
    _syncNodes(_trailingNodes, widget.trailing.length, 'trailing action');
    final rtl = _dir < 0;
    final canSwipe = widget.enabled && (widget.leading.isNotEmpty || widget.trailing.isNotEmpty);

    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(background: AeroColor.surface),
      className: widget.className,
      style: widget.style,
    );
    Widget surface = buildAeroBox(context, s, child: widget.child);
    if (widget.focusable) {
      surface = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(theme.radii.md),
          border: _focus.hasPrimaryFocus ? Border.all(color: c.accent, width: 2) : null,
        ),
        child: surface,
      );
    }

    Widget out = LayoutBuilder(builder: (context, constraints) {
      _width = constraints.maxWidth.isFinite ? constraints.maxWidth : 0;
      return AnimatedBuilder(
        animation: Listenable.merge([_x, _arm]),
        child: surface,
        builder: (context, surface) {
          final x = _x.value;
          final dx = x * _dir;
          final open = x.abs() > 0.5;
          final leftSide = rtl ? AeroSwipeSide.trailing : AeroSwipeSide.leading;
          final rightSide = rtl ? AeroSwipeSide.leading : AeroSwipeSide.trailing;
          return ClipRect(
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: math.max(0, dx),
                  child: _panel(leftSide, math.max(0, dx), atLeft: true),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: math.max(0, -dx),
                  child: _panel(rightSide, math.max(0, -dx), atLeft: false),
                ),
                Transform.translate(
                  offset: Offset(dx, 0),
                  child: Stack(
                    children: [
                      surface!,
                      if (open)
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            excludeFromSemantics: true,
                            onTap: _close,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    });

    if (canSwipe) {
      out = GestureDetector(
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        onHorizontalDragCancel: _onDragCancel,
        child: out,
      );
    }

    out = TapRegion(
      onTapOutside: _openSide != null ? (_) => _close() : null,
      child: out,
    );

    out = Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowLeft): _RevealIntent(towardLeft: true),
        SingleActivator(LogicalKeyboardKey.arrowRight): _RevealIntent(towardLeft: false),
        SingleActivator(LogicalKeyboardKey.escape): _DismissIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _RevealIntent: _keyReveal,
          _DismissIntent: _keyDismiss,
        },
        child: Focus(
          focusNode: _focus,
          canRequestFocus: widget.focusable && widget.enabled,
          skipTraversal: !(widget.focusable && widget.enabled),
          child: out,
        ),
      ),
    );

    final actions = <CustomSemanticsAction, VoidCallback>{
      if (widget.enabled)
        for (final a in [...widget.leading, ...widget.trailing])
          CustomSemanticsAction(label: a.semanticLabel ?? a.label): () => _runAction(a),
    };
    return MergeSemantics(
      child: Semantics(
        customSemanticsActions: actions.isEmpty ? null : actions,
        child: out,
      ),
    );
  }

  /// The actions on one physical edge, [revealed] wide.
  Widget _panel(AeroSwipeSide side, double revealed, {required bool atLeft}) {
    final acts = _actions(side);
    // Built even at zero width, so the action focus nodes stay attached and
    // a keyboard open can move focus straight to them.
    if (acts.isEmpty) return const SizedBox.shrink();
    final nodes = side == AeroSwipeSide.leading ? _leadingNodes : _trailingNodes;
    final n = acts.length;
    final t = _arm.value.clamp(0.0, 1.0);
    final extent = _actionExtent;
    final boxes = <Widget>[];
    for (var i = 0; i < n; i++) {
      final box = _ActionBox(
        action: acts[i],
        focusNode: nodes[i],
        extent: extent,
        // Stretched across the row, the primary's label hugs the row's edge.
        alignX: i == 0 ? (atLeft ? t : -t) : 0,
        onPressed: () => _runAction(acts[i]),
      );
      if (i == 0) {
        boxes.add(Expanded(child: box));
      } else {
        final share = lerpDouble(1 / n, 0, t)!;
        boxes.add(SizedBox(width: revealed * share, child: box));
      }
    }
    return ExcludeSemantics(
      child: ExcludeFocus(
        excluding: _openSide != side || _firing,
        child: Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: atLeft ? boxes : boxes.reversed.toList(),
        ),
      ),
    );
  }
}

class _ActionBox extends StatelessWidget {
  const _ActionBox({
    required this.action,
    required this.focusNode,
    required this.extent,
    required this.alignX,
    required this.onPressed,
  });

  final AeroSwipeAction action;
  final FocusNode focusNode;
  final double extent;
  final double alignX;
  final VoidCallback onPressed;

  static AeroStyle _tone(AeroSwipeActionTone tone) => switch (tone) {
        AeroSwipeActionTone.neutral => const AeroStyle(background: AeroColor.muted, foreground: AeroColor.background),
        AeroSwipeActionTone.accent => const AeroStyle(background: AeroColor.accent, foreground: AeroColor.onAccent),
        AeroSwipeActionTone.destructive =>
          const AeroStyle(background: AeroColor.destructive, foreground: AeroColor.onDestructive),
      };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    return AeroPressable(
      onPressed: onPressed,
      scale: 1,
      showFocusRing: false,
      focusNode: focusNode,
      semanticLabel: action.semanticLabel ?? action.label,
      child: Builder(builder: (context) {
        final states = AeroInteraction.of(context);
        final s = resolveAeroStyle(
          context,
          base: _tone(action.tone),
          className: action.className,
          style: action.style,
          states: states,
        );
        final bg = (s.background ?? AeroColor.muted).resolve(theme.colors);
        final fg = (s.foreground ?? AeroColor.background).resolve(theme.colors);
        final pressed = states.contains(AeroState.pressed);
        final focused = states.contains(AeroState.focused);
        return LayoutBuilder(builder: (context, constraints) {
          final w = constraints.maxWidth.isFinite ? constraints.maxWidth : extent;
          final content = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  if (action.icon != null) IconTheme.merge(data: IconThemeData(color: fg, size: 22), child: action.icon!),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: extent - 12),
                    child: Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography
                          .textStyle(size: AeroTextSize.xs, color: fg)
                          .copyWith(fontWeight: theme.typography.strongWeight),
                    ),
                  ),
                ],
              ),
            ),
          );
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(theme.radii.md),
              border: focused ? Border.all(color: fg, width: 2) : null,
            ),
            child: ColoredBox(
              color: pressed ? Color.alphaBlend(fg.withValues(alpha: 0.18), bg) : bg,
              child: ClipRect(
                child: OverflowBox(
                  minWidth: extent,
                  maxWidth: extent,
                  alignment: Alignment(alignX, 0),
                  child: Opacity(
                    opacity: (w / (extent * 0.6)).clamp(0.0, 1.0),
                    child: Center(child: content),
                  ),
                ),
              ),
            ),
          );
        });
      }),
    );
  }
}

class _RevealIntent extends Intent {
  const _RevealIntent({required this.towardLeft});

  /// Reveal what a swipe toward the physical left would.
  final bool towardLeft;
}

class _DismissIntent extends Intent {
  const _DismissIntent();
}

class _CallbackAction<I extends Intent> extends Action<I> {
  _CallbackAction(this._enabled, this._run);

  final bool Function(I intent) _enabled;
  final void Function(I intent) _run;

  @override
  bool isEnabled(I intent) => _enabled(intent);

  @override
  Object? invoke(I intent) {
    _run(intent);
    return null;
  }
}
