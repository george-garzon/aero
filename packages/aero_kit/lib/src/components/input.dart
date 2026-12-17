// AeroInput and AeroInput.search.
//
// Installed by `aero add input`. Yours to edit.
//
// Wraps Flutter's TextField, so selection handles, the text context menu,
// autofill and input methods behave as the platform expects. Needs an
// `AeroApp` (or `MaterialApp`) above it for text-editing localizations.

import 'dart:math' as math;

import 'package:flutter/material.dart' show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How an input sits on the page.
enum AeroInputVariant {
  /// Surface fill and a hairline border. For forms.
  outlined,

  /// A quiet fill, no border. For search bars and dense screens.
  filled,

  /// Frosted glass, for fields floating over maps and photos.
  glass,
}

/// A single-line (or multi-line) text field with a label, helper or error
/// text, and optional leading and trailing widgets.
///
/// ```dart
/// AeroInput(
///   label: 'Email',
///   placeholder: 'you@example.com',
///   keyboardType: TextInputType.emailAddress,
///   autofillHints: const [AutofillHints.email],
///   error: emailError,
/// )
/// AeroInput.search(onChanged: filter)
/// AeroInput(label: 'Password', obscureText: true, revealable: true)
/// AeroInput(label: 'Notes', minLines: 3, maxLines: 6, maxLength: 280, showCounter: true)
/// ```
///
/// With [minLines] the field starts that many lines tall and grows with its
/// text up to [maxLines] (`null`: no limit), like a textarea.
class AeroInput extends StatefulWidget {
  const AeroInput({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.leading,
    this.trailing,
    this.variant = AeroInputVariant.outlined,
    this.clearable = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.obscureText = false,
    this.autocorrect = true,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.semanticLabel,
    this.capsule = false,
    this.revealable = false,
    this.showCounter = false,
    this.minLines,
    this.className,
    this.style,
  });

  /// A rounded search field with a search glyph and a clear button.
  const AeroInput.search({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder = 'Search',
    this.variant = AeroInputVariant.filled,
    this.trailing,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.semanticLabel = 'Search',
    this.className,
    this.style,
  })  : label = null,
        helper = null,
        error = null,
        leading = const _SearchGlyph(),
        clearable = true,
        keyboardType = TextInputType.text,
        textInputAction = TextInputAction.search,
        textCapitalization = TextCapitalization.none,
        autofillHints = null,
        obscureText = false,
        autocorrect = false,
        readOnly = false,
        maxLines = 1,
        maxLength = null,
        inputFormatters = null,
        capsule = true,
        revealable = false,
        showCounter = false,
        minLines = null;

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Shown above the field and read with it.
  final String? label;
  final String? placeholder;

  /// A hint under the field. Replaced by [error] when there is one.
  final String? helper;

  /// Marks the field invalid and is announced when it appears.
  final String? error;
  final Widget? leading;
  final Widget? trailing;
  final AeroInputVariant variant;

  /// Show a clear button while the field has text.
  final bool clearable;
  final TextInputType? keyboardType;

  /// The keyboard's action key: next, done, search…
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool autocorrect;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final int? maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Read for the field when there is no visible [label].
  final String? semanticLabel;

  /// Fully rounded ends, as search fields have.
  final bool capsule;

  /// With [obscureText], adds an eye button that shows and hides the text.
  /// It is labelled "Show password" or "Hide password" for screen readers.
  final bool revealable;

  /// With [maxLength], shows a live `12/80` count under the field, end-aligned.
  final bool showCounter;

  /// The field's starting height in lines. It grows with the text up to
  /// [maxLines]. Raises [maxLines] to match if it is lower.
  final int? minLines;

  /// Utility classes for the field's container: `bg-*`, `border-*`,
  /// `rounded-*`, `px-*`/`py-*`, `min-h-*`, `glass`/`glass-thin`/`glass-thick`
  /// and `focus:`/`disabled:` variants of them. Other utilities are ignored.
  final String? className;

  /// A typed style for the field's container, applied after [className].
  final AeroStyle? style;

  @override
  State<AeroInput> createState() => _AeroInputState();
}

class _AeroInputState extends State<AeroInput> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _revealed = false;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(AeroInput old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final focused = _focus.hasFocus;
    final invalid = widget.error != null;
    final radius = widget.capsule ? 999.0 : theme.radii.lg;
    final reduce = aeroReduceMotion(context);
    final textStyle = theme.typography.textStyle(color: c.foreground);
    final showClear = widget.clearable && _controller.text.isNotEmpty && widget.enabled && !widget.readOnly;
    final obscure = widget.obscureText && !_revealed;
    final showReveal = widget.obscureText && widget.revealable;
    final minLines = widget.obscureText ? null : widget.minLines;
    final maxLines = widget.obscureText
        ? 1
        : (minLines != null && widget.maxLines != null ? math.max(widget.maxLines!, minLines) : widget.maxLines);
    final multiline = maxLines != 1 || (minLines ?? 1) > 1;

    final field = Material(
      type: MaterialType.transparency,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        autofocus: widget.autofocus,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        autofillHints: widget.autofillHints,
        obscureText: obscure,
        autocorrect: widget.autocorrect && !widget.obscureText,
        enableSuggestions: !widget.obscureText,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: widget.maxLength,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        onTapOutside: (_) => _focus.unfocus(),
        style: textStyle,
        cursorColor: c.accent,
        cursorWidth: 2,
        cursorRadius: const Radius.circular(1),
        // Keeps the field and its helper text clear of the keyboard.
        scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: widget.placeholder,
          hintStyle: textStyle.copyWith(color: c.muted),
          counterText: '',
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );

    // Component defaults < className < style, resolved against the field's
    // own focus and enabled state so `focus:` and `disabled:` work.
    final s = resolveAeroStyle(
      context,
      base: AeroStyle(
        background: switch (widget.variant) {
          AeroInputVariant.outlined => AeroColor.surface,
          AeroInputVariant.filled => AeroColor.subtle,
          AeroInputVariant.glass => AeroColor.transparent,
        },
        borderWidth: 1,
        borderColor: widget.variant == AeroInputVariant.outlined ? AeroColor.border : AeroColor.transparent,
        radius: AeroCorner.value(radius),
        padding: AeroInsets(
          start: widget.leading != null ? 12 : 14,
          end: showClear || showReveal ? 4 : 14,
          top: multiline ? 10 : 0,
          bottom: multiline ? 10 : 0,
        ),
        minHeight: math.max(theme.minTouchTarget, 44),
      ),
      className: widget.className,
      style: widget.style,
      states: {if (focused) AeroState.focused, if (!widget.enabled) AeroState.disabled},
    );
    final r = s.radius?.resolve(theme.radii) ?? radius;
    final borderColor = invalid
        ? c.destructive
        : focused
            ? c.accent
            : (s.borderColor ?? AeroColor.transparent).resolve(c);
    // The glass variant, or a `glass*` utility in className / style.glass.
    final glass = s.glass ?? (widget.variant == AeroInputVariant.glass ? AeroGlassMaterial.regular : null);
    final ring = focused
        ? [BoxShadow(color: (invalid ? c.destructive : c.accent).withValues(alpha: 0.22), spreadRadius: 3)]
        : const <BoxShadow>[];

    Widget box = Row(
      spacing: 10,
      children: [
        if (widget.leading != null)
          IconTheme.merge(data: IconThemeData(color: c.muted, size: 20), child: ExcludeSemantics(child: widget.leading!)),
        Expanded(child: field),
        if (showClear) _ClearButton(onPressed: _clear),
        if (showReveal)
          _RevealButton(
            revealed: _revealed,
            onPressed: widget.enabled ? () => setState(() => _revealed = !_revealed) : null,
          ),
        if (widget.trailing != null) IconTheme.merge(data: IconThemeData(color: c.muted, size: 20), child: widget.trailing!),
      ],
    );
    box = Padding(padding: (s.padding ?? const AeroInsets()).resolve(), child: box);
    box = ConstrainedBox(
      constraints: BoxConstraints(minHeight: s.minHeight ?? 0),
      child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: box),
    );

    final outline = AnimatedContainer(
      duration: reduce ? Duration.zero : theme.motion.fast,
      curve: theme.motion.standard,
      decoration: BoxDecoration(
        // On glass, `bg-*` tints the glass instead (as in AeroBox).
        color: glass != null ? null : (s.background ?? AeroColor.transparent).resolve(c),
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: borderColor, width: s.borderWidth ?? 1),
        boxShadow: ring,
      ),
      child: box,
    );

    Widget surface = glass != null
        ? AeroGlass(
            material: glass,
            borderRadius: BorderRadius.circular(r),
            tint: s.background == null || s.background == AeroColor.transparent ? null : s.background,
            child: outline,
          )
        : outline;
    surface = Opacity(opacity: widget.enabled ? 1 : 0.5, child: surface);

    final below = widget.error ?? widget.helper;
    final counted = widget.showCounter && widget.maxLength != null;
    Widget? belowText = below == null
        ? null
        : Semantics(
            liveRegion: invalid,
            child: Text(
              below,
              style: theme.typography.textStyle(color: invalid ? c.destructive : c.muted, size: AeroTextSize.sm),
            ),
          );
    if (counted) {
      final length = _controller.text.characters.length;
      final atLimit = length >= widget.maxLength!;
      belowText = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(child: belowText ?? const SizedBox.shrink()),
          Semantics(
            label: '$length of ${widget.maxLength} characters',
            excludeSemantics: true,
            child: Text(
              '$length/${widget.maxLength}',
              style: theme.typography
                  .textStyle(color: atLimit ? c.destructive : c.muted, size: AeroTextSize.sm)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (widget.label != null)
                Text(widget.label!,
                    style: theme.typography.textStyle(color: c.foreground, size: AeroTextSize.sm).copyWith(fontWeight: FontWeight.w500))
              else if (widget.semanticLabel != null)
                Semantics(label: widget.semanticLabel, child: const SizedBox.shrink()),
              surface,
            ],
          ),
        ),
        ?belowText,
      ],
    );
  }
}

class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: 'Clear text',
      focusRadius: BorderRadius.circular(999),
      scale: 0.85,
      child: SizedBox.square(
        dimension: theme.minTouchTarget,
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.7), shape: BoxShape.circle),
            child: CustomPaint(painter: _CrossPainter(c.surface)),
          ),
        ),
      ),
    );
  }
}

/// The eye button of a revealable password field. A full touch target.
class _RevealButton extends StatelessWidget {
  const _RevealButton({required this.revealed, required this.onPressed});

  final bool revealed;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final reduce = aeroReduceMotion(context);
    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: revealed ? 'Hide password' : 'Show password',
      focusRadius: BorderRadius.circular(999),
      scale: 0.85,
      child: SizedBox.square(
        dimension: theme.minTouchTarget,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: revealed ? 0 : 1),
            duration: reduce ? Duration.zero : theme.motion.fast,
            curve: theme.motion.standard,
            builder: (context, slash, _) => SizedBox.square(
              dimension: 20,
              child: CustomPaint(painter: _EyePainter(color: theme.colors.muted, slash: slash)),
            ),
          ),
        ),
      ),
    );
  }
}

/// An eye; [slash] 1 strikes it through (text hidden), 0 leaves it open.
class _EyePainter extends CustomPainter {
  _EyePainter({required this.color, required this.slash});
  final Color color;
  final double slash;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final eye = Path()
      ..moveTo(s * 0.06, s * 0.5)
      ..quadraticBezierTo(s * 0.5, s * 0.05, s * 0.94, s * 0.5)
      ..quadraticBezierTo(s * 0.5, s * 0.95, s * 0.06, s * 0.5)
      ..close();
    canvas.drawPath(eye, p);
    canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.13, p);
    if (slash > 0) {
      final a = Offset(s * 0.16, s * 0.16);
      final b = Offset(s * 0.84, s * 0.84);
      canvas.drawLine(a, Offset.lerp(a, b, slash.clamp(0.0, 1.0))!, p);
    }
  }

  @override
  bool shouldRepaint(_EyePainter old) => old.color != color || old.slash != slash;
}

class _CrossPainter extends CustomPainter {
  _CrossPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final a = size.width * 0.33, b = size.width * 0.67;
    canvas.drawLine(Offset(a, a), Offset(b, b), p);
    canvas.drawLine(Offset(b, a), Offset(a, b), p);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => old.color != color;
}

/// A magnifying glass drawn with the icon color, so search needs no icon font.
class _SearchGlyph extends StatelessWidget {
  const _SearchGlyph();

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    final size = icon.size ?? 20;
    return SizedBox.square(dimension: size, child: CustomPaint(painter: _SearchPainter(icon.color ?? AeroTheme.of(context).colors.muted)));
  }
}

class _SearchPainter extends CustomPainter {
  _SearchPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(s * 0.44, s * 0.44), s * 0.28, p);
    canvas.drawLine(Offset(s * 0.65, s * 0.65), Offset(s * 0.86, s * 0.86), p);
  }

  @override
  bool shouldRepaint(_SearchPainter old) => old.color != color;
}
