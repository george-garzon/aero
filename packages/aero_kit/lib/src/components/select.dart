// AeroSelect: a field that opens a bottom sheet of options.
//
// Installed by `aero add select`. Yours to edit.
//
// Needs `input` (for the field looks and the search field) and `bottom-sheet`.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'bottom_sheet.dart';
import 'input.dart';

/// One choice in an [AeroSelect].
@immutable
class AeroSelectOption<T> {
  const AeroSelectOption({required this.value, required this.label, this.description, this.icon, this.enabled = true});

  final T value;

  /// Shown in the list and, once chosen, in the field.
  final String label;

  /// A muted second line in the list.
  final String? description;

  /// Usually an `Icon` or a small image; shown in the list and in the field.
  final Widget? icon;

  /// Disabled options are shown dimmed and can't be picked.
  final bool enabled;
}

/// A form field that picks one value from a list in a bottom sheet.
///
/// ```dart
/// AeroSelect<String>(
///   label: 'Country',
///   value: country,
///   searchable: true,
///   options: const [
///     AeroSelectOption(value: 'pt', label: 'Portugal'),
///     AeroSelectOption(value: 'jp', label: 'Japan'),
///   ],
///   onChanged: (v) => setState(() => country = v),
/// )
/// ```
///
/// The field looks like an [AeroInput] of the same [variant], with the same
/// label, helper and error layout. Tapping it (or Enter / Space when focused)
/// opens [showAeroSheet] with a checkmarked list; picking an option closes the
/// sheet and calls [onChanged]. With [searchable], an [AeroInput.search] above
/// the list filters by label and description as you type. When the sheet
/// closes, focus returns to the field.
class AeroSelect<T> extends StatefulWidget {
  const AeroSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select',
    this.helper,
    this.error,
    this.variant = AeroInputVariant.outlined,
    this.searchable = false,
    this.searchPlaceholder = 'Search',
    this.sheetTitle,
    this.glassSheet = false,
    this.semanticLabel,
    this.haptic = AeroHaptic.selection,
    this.focusNode,
    this.autofocus = false,
  });

  final List<AeroSelectOption<T>> options;

  /// The chosen value, or `null` for none (the [placeholder] shows).
  final T? value;

  /// `null` disables the field.
  final ValueChanged<T>? onChanged;

  /// Shown above the field, read with it and used as the sheet's title.
  final String? label;

  /// Shown while nothing is chosen.
  final String placeholder;

  /// A hint under the field. Replaced by [error] when there is one.
  final String? helper;

  /// Marks the field invalid and is announced when it appears.
  final String? error;

  /// `outlined`, `filled` or `glass`, as for [AeroInput].
  final AeroInputVariant variant;

  /// Adds a search field above the list.
  final bool searchable;
  final String searchPlaceholder;

  /// The heading in the sheet. Defaults to [label].
  final String? sheetTitle;

  /// Show the list on a glass sheet: `showAeroSheet(glass: true)`.
  final bool glassSheet;

  /// Names the field when there is no visible [label].
  final String? semanticLabel;

  /// Played when an option is picked.
  final AeroHaptic haptic;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<AeroSelect<T>> createState() => _AeroSelectState<T>();
}

/// Wraps the picked value, so a `null` option is told apart from dismissing.
class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

class _AeroSelectState<T> extends State<AeroSelect<T>> {
  FocusNode? _ownFocus;
  bool _open = false;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'AeroSelect'));

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  AeroSelectOption<T>? get _selected {
    for (final o in widget.options) {
      if (o.value == widget.value) return o;
    }
    return null;
  }

  Future<void> _openSheet() async {
    if (widget.onChanged == null || _open) return;
    setState(() => _open = true);
    final long = widget.searchable || widget.options.length > 7;
    final picked = await showAeroSheet<_Picked<T>>(
      context: context,
      glass: widget.glassSheet,
      semanticLabel: widget.sheetTitle ?? widget.label ?? widget.semanticLabel ?? 'Options',
      detents: long ? const [AeroSheetDetent.medium, AeroSheetDetent.large] : const [AeroSheetDetent.content],
      builder: (context) => _SelectSheet<T>(
        title: widget.sheetTitle ?? widget.label,
        options: widget.options,
        value: widget.value,
        searchable: widget.searchable,
        searchPlaceholder: widget.searchPlaceholder,
        glass: widget.glassSheet,
        scrollable: long,
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    _focus.requestFocus();
    if (picked == null || widget.onChanged == null) return;
    aeroHaptic(context, widget.haptic);
    if (picked.value != widget.value) widget.onChanged!(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final enabled = widget.onChanged != null;
    final invalid = widget.error != null;
    final reduce = aeroReduceMotion(context);
    final radius = theme.radii.lg;
    final selected = _selected;
    final textStyle = theme.typography.textStyle(color: c.foreground);
    final onGlass = widget.variant == AeroInputVariant.glass;
    final placeholderColor = onGlass ? c.foreground.withValues(alpha: 0.78) : c.muted;

    final borderColor = invalid
        ? c.destructive
        : _open
        ? c.accent
        : widget.variant == AeroInputVariant.outlined
        ? c.border
        : c.border.withValues(alpha: 0);
    final ring = _open
        ? [BoxShadow(color: (invalid ? c.destructive : c.accent).withValues(alpha: 0.22), spreadRadius: 3)]
        : const <BoxShadow>[];

    Widget row = Row(
      spacing: 10,
      children: [
        if (selected?.icon != null)
          IconTheme.merge(
            data: IconThemeData(color: c.foreground, size: 20),
            child: selected!.icon!,
          ),
        Expanded(
          child: Text(
            selected?.label ?? widget.placeholder,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(color: selected == null ? placeholderColor : c.foreground),
          ),
        ),
        AnimatedRotation(
          turns: _open ? 0.5 : 0,
          duration: reduce ? Duration.zero : theme.motion.normal,
          curve: theme.motion.standard,
          child: SizedBox.square(
            dimension: 18,
            child: CustomPaint(painter: _ChevronPainter(onGlass ? placeholderColor : c.muted)),
          ),
        ),
      ],
    );
    row = Padding(padding: const EdgeInsetsDirectional.only(start: 14, end: 12), child: row);
    row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: math.max(theme.minTouchTarget, 44)),
      child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: row),
    );

    final outline = AnimatedContainer(
      duration: reduce ? Duration.zero : theme.motion.fast,
      curve: theme.motion.standard,
      decoration: BoxDecoration(
        color: switch (widget.variant) {
          AeroInputVariant.outlined => c.surface,
          AeroInputVariant.filled => c.subtle,
          AeroInputVariant.glass => c.surface.withValues(alpha: 0),
        },
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: ring,
      ),
      child: row,
    );

    Widget surface = onGlass
        ? AeroGlass(material: AeroGlassMaterial.regular, borderRadius: BorderRadius.circular(radius), child: outline)
        : outline;

    final name = widget.label ?? widget.semanticLabel;
    surface = AeroPressable(
      onPressed: enabled ? _openSheet : null,
      focusNode: _focus,
      autofocus: widget.autofocus,
      focusRadius: BorderRadius.circular(radius),
      scale: 0.985,
      child: Semantics(
        label: name,
        value: selected?.label ?? '',
        hint: selected == null ? widget.placeholder : null,
        expanded: _open,
        excludeSemantics: true,
        child: surface,
      ),
    );
    surface = Opacity(opacity: enabled ? 1 : 0.5, child: surface);

    final below = widget.error ?? widget.helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (widget.label != null)
          ExcludeSemantics(
            child: Text(
              widget.label!,
              style: theme.typography
                  .textStyle(color: c.foreground, size: AeroTextSize.sm)
                  .copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        surface,
        if (below != null)
          Semantics(
            liveRegion: invalid,
            child: Text(
              below,
              style: theme.typography.textStyle(color: invalid ? c.destructive : c.muted, size: AeroTextSize.sm),
            ),
          ),
      ],
    );
  }
}

class _SelectSheet<T> extends StatefulWidget {
  const _SelectSheet({
    required this.title,
    required this.options,
    required this.value,
    required this.searchable,
    required this.searchPlaceholder,
    required this.glass,
    required this.scrollable,
  });

  final String? title;
  final List<AeroSelectOption<T>> options;
  final T? value;
  final bool searchable;
  final String searchPlaceholder;
  final bool glass;
  final bool scrollable;

  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T> extends State<_SelectSheet<T>> {
  String _query = '';

  List<AeroSelectOption<T>> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.options;
    return [
      for (final o in widget.options)
        if (o.label.toLowerCase().contains(q) || (o.description?.toLowerCase().contains(q) ?? false)) o,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final secondary = widget.glass ? c.foreground.withValues(alpha: 0.78) : c.muted;
    final visible = _visible;

    final header = <Widget>[
      if (widget.title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
          child: Semantics(
            header: true,
            child: Text(
              widget.title!,
              style: theme.typography
                  .textStyle(color: c.foreground, size: AeroTextSize.lg)
                  .copyWith(fontWeight: theme.typography.strongWeight),
            ),
          ),
        ),
      if (widget.searchable)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: AeroInput.search(
            placeholder: widget.searchPlaceholder,
            variant: widget.glass ? AeroInputVariant.glass : AeroInputVariant.filled,
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
    ];

    final rows = <Widget>[
      if (visible.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Semantics(
            liveRegion: true,
            child: Text(
              'No matches',
              textAlign: TextAlign.center,
              style: theme.typography.textStyle(color: secondary),
            ),
          ),
        ),
      for (final o in visible)
        _OptionRow<T>(
          option: o,
          selected: o.value == widget.value,
          secondary: secondary,
          onPressed: o.enabled ? () => Navigator.of(context).pop(_Picked<T>(o.value)) : null,
        ),
    ];

    final list = ListView(
      shrinkWrap: !widget.scrollable,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      children: rows,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...header,
        widget.scrollable ? Expanded(child: list) : Flexible(child: list),
      ],
    );
  }
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({required this.option, required this.selected, required this.secondary, required this.onPressed});

  final AeroSelectOption<T> option;
  final bool selected;
  final Color secondary;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final textStyle = theme.typography.textStyle(color: c.foreground);
    return AeroPressable(
      onPressed: onPressed,
      selected: selected,
      checked: selected,
      scale: 0.98,
      focusRadius: BorderRadius.circular(theme.radii.md),
      // Merges into the pressable's node.
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        child: Builder(
          builder: (context) {
            final pressed = AeroInteraction.of(context).contains(AeroState.pressed);
            return Opacity(
              opacity: option.enabled ? 1 : 0.45,
              child: AnimatedContainer(
                duration: aeroReduceMotion(context) ? Duration.zero : theme.motion.fast,
                constraints: BoxConstraints(minHeight: theme.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: pressed ? c.subtle : c.subtle.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(theme.radii.md),
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    if (option.icon != null)
                      IconTheme.merge(
                        data: IconThemeData(color: c.foreground, size: 22),
                        child: option.icon!,
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            option.label,
                            style: textStyle.copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
                          ),
                          if (option.description != null)
                            Text(
                              option.description!,
                              style: theme.typography.textStyle(color: secondary, size: AeroTextSize.sm),
                            ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 20,
                      child: selected ? CustomPaint(painter: _CheckPainter(c.accent)) : null,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.25, s * 0.38)
        ..lineTo(s * 0.5, s * 0.63)
        ..lineTo(s * 0.75, s * 0.38),
      p,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.2, s * 0.52)
        ..lineTo(s * 0.42, s * 0.74)
        ..lineTo(s * 0.8, s * 0.28),
      p,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color;
}
