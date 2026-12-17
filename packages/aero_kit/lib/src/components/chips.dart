// AeroChip, AeroChipGroup and AeroTagInput.
//
// Installed by `aero add chips`. Yours to edit.
//
// AeroTagInput wraps Flutter's TextField, so it needs an `AeroApp` (or
// `MaterialApp`) above it for text-editing localizations.

import 'dart:math' as math;

import 'package:flutter/material.dart' show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How a chip sits on the page.
enum AeroChipVariant {
  /// A hairline outline. Selected chips fill with a soft accent tint.
  outline,

  /// A quiet fill. Selected chips fill with the accent.
  soft,

  /// Frosted glass, for chips over photos and maps.
  glass,
}

/// How an [AeroChipGroup] lays out its chips.
enum AeroChipLayout {
  /// Chips flow onto as many lines as they need.
  wrap,

  /// One line that scrolls sideways.
  scroll,
}

/// A compact label that can be selected (a filter) or removed (a tag).
///
/// ```dart
/// AeroChip(label: 'Nonstop', selected: nonstop, onSelected: (v) => setState(() => nonstop = v))
/// AeroChip(label: 'Lisbon', onRemove: () => remove('Lisbon'))
/// ```
///
/// With [onSelected] the chip toggles on tap, Enter or Space and announces
/// its selected state; a check slides in while selected. With [onRemove] it
/// shows a remove button (a full touch target) and exposes a "Remove" custom
/// action to screen readers. A chip with neither is a plain label.
class AeroChip extends StatelessWidget {
  const AeroChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onSelected,
    this.onRemove,
    this.icon,
    this.variant = AeroChipVariant.outline,
    this.className,
    this.style,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.inMutuallyExclusiveGroup = false,
  });

  final String label;
  final bool selected;

  /// Makes the chip selectable. Called with the new state.
  final ValueChanged<bool>? onSelected;

  /// Makes the chip removable.
  final VoidCallback? onRemove;

  /// Usually an `Icon`, sized to the text.
  final Widget? icon;
  final AeroChipVariant variant;

  /// Utility classes over the defaults (`h-8 px-3 rounded-full text-sm`).
  final String? className;
  final AeroStyle? style;
  final String? semanticLabel;

  /// Played on select and remove.
  final AeroHaptic haptic;

  /// Announce the chip as one of a single-choice set. [AeroChipGroup] sets
  /// it when `multiple` is false.
  final bool inMutuallyExclusiveGroup;

  /// The visual style for a variant, selected or not.
  static AeroStyle variantStyle(AeroChipVariant v, {bool selected = false}) => switch ((v, selected)) {
    (AeroChipVariant.outline, false) => const AeroStyle(
      background: AeroColor.transparent,
      foreground: AeroColor.foreground,
      borderWidth: 1,
      borderColor: AeroColor.border,
    ),
    (AeroChipVariant.outline, true) => const AeroStyle(
      background: AeroColor.role(AeroColorRole.accent, 0.12),
      foreground: AeroColor.accent,
      borderWidth: 1,
      borderColor: AeroColor.accent,
    ),
    (AeroChipVariant.soft, false) => const AeroStyle(
      background: AeroColor.subtle,
      foreground: AeroColor.foreground,
      borderWidth: 1,
      borderColor: AeroColor.transparent,
    ),
    (AeroChipVariant.soft, true) => const AeroStyle(
      background: AeroColor.accent,
      foreground: AeroColor.onAccent,
      borderWidth: 1,
      borderColor: AeroColor.transparent,
    ),
    (AeroChipVariant.glass, false) => const AeroStyle(
      glass: AeroGlassMaterial.thin,
      foreground: AeroColor.foreground,
      elevation: AeroElevation.none,
    ),
    (AeroChipVariant.glass, true) => const AeroStyle(
      glass: AeroGlassMaterial.thin,
      background: AeroColor.accent,
      foreground: AeroColor.onAccent,
      elevation: AeroElevation.none,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final selectable = onSelected != null;
    final removable = onRemove != null;
    final reduce = aeroReduceMotion(context);
    const crossWidth = 30.0;

    Widget visual(BuildContext context) {
      final s = resolveAeroStyle(
        context,
        base: AeroStyle(
          padding: AeroInsets(start: 12, end: removable ? 2 : 12),
          minHeight: 32,
          radius: const AeroCorner.token(AeroRadius.full),
          textSize: AeroTextSize.sm,
          fontWeight: FontWeight.w500,
          direction: Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.center,
          gap: 6,
          maxLines: 1,
          animate: variant == AeroChipVariant.glass ? null : true,
        ).merge(variantStyle(variant, selected: selected)),
        className: className,
        style: style,
        states: selectable ? AeroInteraction.of(context) : const {},
      );
      final fg = s.foreground?.resolve(theme.colors) ?? theme.colors.foreground;
      final size =
          theme.typography.metrics(s.textSize ?? AeroTextSize.sm).fontSize * MediaQuery.textScalerOf(context).scale(1);
      return buildAeroBox(
        context,
        s,
        children: [
          if (selectable)
            AnimatedSize(
              duration: reduce ? Duration.zero : theme.motion.normal,
              curve: theme.motion.standard,
              child: selected
                  ? SizedBox.square(
                      dimension: size,
                      child: CustomPaint(painter: _ChipCheckPainter(fg)),
                    )
                  : const SizedBox.shrink(),
            ),
          if (icon != null)
            IconTheme.merge(
              data: IconThemeData(color: fg, size: size * 1.15),
              child: icon!,
            ),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (removable)
            SizedBox(
              width: crossWidth,
              height: size,
              child: Center(
                child: SizedBox.square(
                  dimension: size * 0.85,
                  child: CustomPaint(painter: _ChipCrossPainter(fg)),
                ),
              ),
            ),
        ],
      );
    }

    void remove() {
      aeroHaptic(context, haptic);
      onRemove!();
    }

    // The chip is drawn 32 tall and centred in a box at least the theme's
    // touch target tall, so it stays compact but is easy to hit.
    Widget chip = ConstrainedBox(
      constraints: BoxConstraints(minHeight: theme.minTouchTarget),
      child: Center(widthFactor: 1, child: Builder(builder: visual)),
    );
    // The label is announced once, by the chip's own node; the remove
    // action lives on that node too, so it is offered with the chip.
    chip = Semantics(
      inMutuallyExclusiveGroup: inMutuallyExclusiveGroup ? true : null,
      customSemanticsActions: removable ? {CustomSemanticsAction(label: 'Remove $label'): remove} : null,
      child: ExcludeSemantics(child: chip),
    );

    if (selectable) {
      chip = AeroPressable(
        onPressed: () => onSelected!(!selected),
        haptic: haptic,
        selected: selected,
        semanticLabel: semanticLabel ?? label,
        focusRadius: BorderRadius.circular(999),
        scale: 0.95,
        child: chip,
      );
    } else {
      chip = Semantics(container: true, label: semanticLabel ?? label, child: chip);
    }
    if (!removable) return chip;

    // The remove target is a full touch target centred on the cross; it
    // overhangs the chip's end a little, so the chip keeps that much margin.
    final hit = theme.minTouchTarget;
    final overhang = math.max(0.0, (hit - crossWidth) / 2 - 2);
    return Semantics(
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: overhang),
            child: chip,
          ),
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            width: hit,
            child: AeroPressable(
              onPressed: remove,
              semanticLabel: 'Remove $label',
              focusRadius: BorderRadius.circular(999),
              scale: 1,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

/// One choice in an [AeroChipGroup].
@immutable
class AeroChipOption<T> {
  const AeroChipOption({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final Widget? icon;
}

/// A set of selectable chips: filters, or a single choice.
///
/// ```dart
/// AeroChipGroup<String>(
///   options: const [
///     AeroChipOption(value: 'nonstop', label: 'Nonstop'),
///     AeroChipOption(value: 'wifi', label: 'Wi-Fi'),
///   ],
///   value: filters,
///   onChanged: (v) => setState(() => filters = v),
/// )
/// ```
///
/// With [multiple] false, picking a chip replaces the selection and the
/// chips are announced as a mutually exclusive group. [AeroChipLayout.scroll]
/// keeps them on one sideways-scrolling line; haptics only play on selection,
/// never while scrolling.
class AeroChipGroup<T> extends StatelessWidget {
  const AeroChipGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.multiple = true,
    this.layout = AeroChipLayout.wrap,
    this.variant = AeroChipVariant.outline,
    this.spacing = 8,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
  });

  final List<AeroChipOption<T>> options;
  final Set<T> value;

  /// `null` disables every chip.
  final ValueChanged<Set<T>>? onChanged;

  /// Allow more than one chip at once.
  final bool multiple;
  final AeroChipLayout layout;
  final AeroChipVariant variant;
  final double spacing;

  /// Space around the chips. In a scroll layout the chips scroll under it.
  final EdgeInsetsGeometry padding;

  /// Names the group for screen readers.
  final String? semanticLabel;
  final AeroHaptic haptic;

  void _toggle(T v, bool on) {
    final next = multiple ? ({...value}..remove(v)) : <T>{};
    if (on) next.add(v);
    if (!multiple && !on) return; // A single choice stays chosen.
    onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final o in options)
        AeroChip(
          label: o.label,
          icon: o.icon,
          variant: variant,
          haptic: haptic,
          inMutuallyExclusiveGroup: !multiple,
          selected: value.contains(o.value),
          onSelected: onChanged == null ? null : (on) => _toggle(o.value, on),
        ),
    ];
    Widget body = switch (layout) {
      AeroChipLayout.wrap => Padding(
        padding: padding,
        child: Wrap(spacing: spacing, children: chips),
      ),
      AeroChipLayout.scroll => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(spacing: spacing, children: chips),
      ),
    };
    if (onChanged == null) body = Opacity(opacity: 0.5, child: body);
    return Semantics(container: true, label: semanticLabel, explicitChildNodes: true, child: body);
  }
}

/// A field that collects short tags as removable chips.
///
/// ```dart
/// AeroTagInput(
///   label: 'Cities',
///   tags: cities,
///   onChanged: (v) => setState(() => cities = v),
/// )
/// ```
///
/// Enter, the keyboard's action key or a comma adds the typed tag (trimmed;
/// empty and duplicate tags are ignored). Backspace in the empty field
/// removes the last tag when the key reaches Flutter: hardware keyboards
/// always, most software keyboards on Android, not reliably on iOS. Every
/// chip also has its own remove button. New chips spring in.
class AeroTagInput extends StatefulWidget {
  const AeroTagInput({
    super.key,
    required this.tags,
    required this.onChanged,
    this.label,
    this.placeholder = 'Add a tag',
    this.helper,
    this.error,
    this.maxTags,
    this.chipVariant = AeroChipVariant.soft,
    this.controller,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
    this.semanticLabel,
  });

  final List<String> tags;

  /// `null` disables the field.
  final ValueChanged<List<String>>? onChanged;

  /// Shown above the field and read with it.
  final String? label;
  final String placeholder;
  final String? helper;

  /// Marks the field invalid and is announced when it appears.
  final String? error;

  /// Stop accepting tags at this many.
  final int? maxTags;
  final AeroChipVariant chipVariant;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  /// Names the field when there is no visible [label].
  final String? semanticLabel;

  @override
  State<AeroTagInput> createState() => _AeroTagInputState();
}

class _AeroTagInputState extends State<AeroTagInput> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  late final Set<String> _seen = {...widget.tags};

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'AeroTagInput'));

  bool get _enabled => widget.onChanged != null;
  bool get _full => widget.maxTags != null && widget.tags.length >= widget.maxTags!;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_rebuild);
    _focus.onKeyEvent = _onKey;
  }

  @override
  void dispose() {
    _focus.removeListener(_rebuild);
    if (_focus.onKeyEvent == _onKey) _focus.onKeyEvent = null;
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _controller.text.isEmpty &&
        widget.tags.isNotEmpty &&
        _enabled) {
      _remove(widget.tags.length - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _add(String raw) {
    if (!_enabled) return;
    final next = [...widget.tags];
    for (final part in raw.split(',')) {
      final t = part.trim();
      if (t.isEmpty || next.contains(t)) continue;
      if (widget.maxTags != null && next.length >= widget.maxTags!) break;
      next.add(t);
    }
    if (next.length != widget.tags.length) widget.onChanged!(next);
  }

  void _remove(int index) {
    if (!_enabled) return;
    final next = [...widget.tags]..removeAt(index);
    widget.onChanged!(next);
  }

  void _onChanged(String v) {
    if (!v.contains(',')) return;
    final cut = v.lastIndexOf(',');
    _add(v.substring(0, cut));
    final rest = v.substring(cut + 1);
    _controller.value = TextEditingValue(
      text: rest,
      selection: TextSelection.collapsed(offset: rest.length),
    );
  }

  void _submit(String v) {
    _add(v);
    _controller.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final focused = _focus.hasFocus;
    final invalid = widget.error != null;
    final reduce = aeroReduceMotion(context);
    final textStyle = theme.typography.textStyle(color: c.foreground);

    final chips = <Widget>[];
    for (var i = 0; i < widget.tags.length; i++) {
      final tag = widget.tags[i];
      Widget chip = AeroChip(label: tag, variant: widget.chipVariant, onRemove: _enabled ? () => _remove(i) : null);
      if (!_seen.contains(tag)) chip = AeroAnimateIn(scale: 0.6, slide: 0, child: chip);
      chips.add(KeyedSubtree(key: ValueKey(tag), child: chip));
    }
    // Tags shown once never animate in again.
    WidgetsBinding.instance.addPostFrameCallback((_) => _seen.addAll(widget.tags));

    final field = Material(
      type: MaterialType.transparency,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: _enabled && !_full,
        textCapitalization: widget.textCapitalization,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        onChanged: _onChanged,
        onSubmitted: _submit,
        onTapOutside: (_) => _focus.unfocus(),
        style: textStyle,
        cursorColor: c.accent,
        cursorWidth: 2,
        cursorRadius: const Radius.circular(1),
        scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: _full ? 'Limit reached' : widget.placeholder,
          hintStyle: textStyle.copyWith(color: c.muted),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );

    final borderColor = invalid
        ? c.destructive
        : focused
        ? c.accent
        : c.border;
    final ring = focused
        ? [BoxShadow(color: (invalid ? c.destructive : c.accent).withValues(alpha: 0.22), spreadRadius: 3)]
        : const <BoxShadow>[];

    final box = AnimatedContainer(
      duration: reduce ? Duration.zero : theme.motion.fast,
      curve: theme.motion.standard,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 14, 0),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(theme.radii.lg),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: ring,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chips.isNotEmpty) Wrap(spacing: 6, children: chips),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(theme.minTouchTarget, 44)),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6),
              child: Align(alignment: AlignmentDirectional.centerStart, child: field),
            ),
          ),
        ],
      ),
    );

    final below = widget.error ?? widget.helper;
    return Opacity(
      opacity: _enabled ? 1 : 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (widget.label != null)
            Text(
              widget.label!,
              style: theme.typography
                  .textStyle(color: c.foreground, size: AeroTextSize.sm)
                  .copyWith(fontWeight: FontWeight.w500),
            )
          else if (widget.semanticLabel != null)
            Semantics(label: widget.semanticLabel, child: const SizedBox.shrink()),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onTap: _enabled ? _focus.requestFocus : null,
            child: box,
          ),
          if (below != null)
            Semantics(
              liveRegion: invalid,
              child: Text(
                below,
                style: theme.typography.textStyle(color: invalid ? c.destructive : c.muted, size: AeroTextSize.sm),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipCheckPainter extends CustomPainter {
  _ChipCheckPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, s * 0.13)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.18, s * 0.52)
        ..lineTo(s * 0.42, s * 0.75)
        ..lineTo(s * 0.84, s * 0.27),
      p,
    );
  }

  @override
  bool shouldRepaint(_ChipCheckPainter old) => old.color != color;
}

class _ChipCrossPainter extends CustomPainter {
  _ChipCrossPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color.withValues(alpha: color.a * 0.75)
      ..strokeWidth = math.max(1.5, s * 0.12)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s * 0.25, s * 0.25), Offset(s * 0.75, s * 0.75), p);
    canvas.drawLine(Offset(s * 0.75, s * 0.25), Offset(s * 0.25, s * 0.75), p);
  }

  @override
  bool shouldRepaint(_ChipCrossPainter old) => old.color != color;
}
