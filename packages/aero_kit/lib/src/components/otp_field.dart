// AeroOtpField: a one-time-code field drawn as cells.
//
// Installed by `aero add otp-field`. Yours to edit.
//
// One real TextField sits, transparent, over the painted cells, so paste,
// `AutofillHints.oneTimeCode` (iOS QuickType, Android autofill) and the
// number keyboard behave as the platform expects. Reading the code from an
// SMS on Android (SMS Retriever / User Consent APIs) is not included: that
// needs a platform plugin. Needs an `AeroApp` (or `MaterialApp`) above it.

import 'dart:math' as math;

import 'package:flutter/material.dart' show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How the cells of an [AeroOtpField] are drawn.
enum AeroOtpVariant {
  /// A rounded box per character.
  boxed,

  /// A line under each character.
  underline,
}

/// A field for a short one-time code, shown one character per cell.
///
/// ```dart
/// AeroOtpField(
///   length: 6,
///   groupSize: 3,
///   error: codeError,
///   onCompleted: verify,
/// )
/// ```
///
/// Type, paste or accept the keyboard's code suggestion; the cell where the
/// next character goes pulses softly while focused. When [error] appears the
/// cells turn destructive and shake once, with a haptic; under reduced
/// motion they only change color. Screen readers see a single text field.
///
/// Not included: reading the code from an SMS on Android automatically.
class AeroOtpField extends StatefulWidget {
  const AeroOtpField({
    super.key,
    this.length = 6,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onCompleted,
    this.obscure = false,
    this.error,
    this.helper,
    this.variant = AeroOtpVariant.boxed,
    this.groupSize,
    this.digitsOnly = true,
    this.enabled = true,
    this.autofocus = false,
    this.semanticLabel = 'Verification code',
    this.errorHaptic = AeroHaptic.medium,
  }) : assert(length > 0),
       assert(groupSize == null || groupSize > 0);

  /// How many characters the code has.
  final int length;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  /// Called once the code has [length] characters.
  final ValueChanged<String>? onCompleted;

  /// Show dots instead of the characters.
  final bool obscure;

  /// Marks the code wrong: destructive cells, a shake and a live announcement.
  final String? error;

  /// A hint under the cells. Replaced by [error] when there is one.
  final String? helper;
  final AeroOtpVariant variant;

  /// Splits the cells into groups with a wider gap: 3 shows `123 456`.
  final int? groupSize;

  /// Accept digits only, with the number keyboard. Set false for letters too.
  final bool digitsOnly;
  final bool enabled;
  final bool autofocus;

  /// What screen readers call the field.
  final String semanticLabel;

  /// Played when [error] appears.
  final AeroHaptic errorHaptic;

  @override
  State<AeroOtpField> createState() => _AeroOtpFieldState();
}

class _AeroOtpFieldState extends State<AeroOtpField> with TickerProviderStateMixin {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController _shake = AnimationController.unbounded(vsync: this);

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'AeroOtpField'));

  String _last = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_focusChanged);
    _last = _controller.text;
  }

  @override
  void didUpdateWidget(AeroOtpField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
    }
    if (old.error == null && widget.error != null) _onError();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_focusChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    _pulse.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _focusChanged() {
    _syncPulse();
    setState(() {});
  }

  /// The pulse runs only while focused, with room left, and motion allowed.
  void _syncPulse() {
    final run = _focus.hasFocus && _controller.text.length < widget.length && !aeroReduceMotion(context);
    if (run && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!run && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  void _changed() {
    final text = _controller.text;
    // The caret always sits after the last character, as the cells show.
    final sel = _controller.selection;
    if (!sel.isCollapsed || sel.baseOffset != text.length) {
      _controller.selection = TextSelection.collapsed(offset: text.length);
    }
    if (text != _last) {
      _last = text;
      if (text.length == widget.length) widget.onCompleted?.call(text);
    }
    _syncPulse();
    setState(() {});
  }

  void _onError() {
    aeroHaptic(context, widget.errorHaptic);
    if (aeroReduceMotion(context)) {
      _shake.value = 0;
      return;
    }
    final bouncy = AeroTheme.of(context).motion.bouncy;
    // A stiffer, looser spring than `bouncy`, started with a kick: it swings
    // a few times around zero and settles there.
    _shake.value = 0;
    _shake.springTo(
      0,
      SpringDescription(mass: bouncy.mass, stiffness: bouncy.stiffness * 2.6, damping: bouncy.damping * 0.5),
      velocity: 700,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final text = _controller.text;
    final focused = _focus.hasFocus;
    final invalid = widget.error != null;
    final reduce = aeroReduceMotion(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final group = widget.groupSize;
    final groupGaps = group == null ? 0 : (widget.length - 1) ~/ group;

    final field = Material(
      type: MaterialType.transparency,
      child: DefaultSelectionStyle(
        cursorColor: const Color(0x00000000),
        selectionColor: const Color(0x00000000),
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          keyboardType: widget.digitsOnly ? TextInputType.number : TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          autocorrect: false,
          enableSuggestions: false,
          obscureText: widget.obscure,
          showCursor: false,
          maxLength: widget.length,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          inputFormatters: [
            if (widget.digitsOnly) FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(widget.length),
          ],
          onChanged: widget.onChanged,
          onTapOutside: (_) => _focus.unfocus(),
          style: const TextStyle(color: Color(0x00000000), fontSize: 1),
          cursorColor: const Color(0x00000000),
          scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          decoration: const InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );

    final cells = LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        const groupGap = 20.0;
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 56.0 * widget.length;
        final room = maxW - gap * (widget.length - 1 - groupGaps) - groupGap * groupGaps;
        final w = math.min(56.0, room / widget.length).clamp(20.0, 56.0);
        final fontSize = math.min(24.0, w * 0.5) * scale;
        final h = math.max(math.max(w * 1.2, theme.minTouchTarget), fontSize * 1.9);
        final children = <Widget>[];
        for (var i = 0; i < widget.length; i++) {
          if (i > 0) {
            final newGroup = group != null && i % group == 0;
            children.add(SizedBox(width: newGroup ? groupGap : gap));
          }
          children.add(
            _Cell(
              width: w,
              height: h,
              fontSize: fontSize,
              char: i < text.length ? text[i] : null,
              obscure: widget.obscure,
              active: focused && i == math.min(text.length, widget.length - 1) && widget.enabled,
              caret: focused && i == text.length,
              invalid: invalid,
              variant: widget.variant,
              pulse: _pulse,
              reduce: reduce,
            ),
          );
        }
        return Row(mainAxisSize: MainAxisSize.min, children: children);
      },
    );

    Widget body = Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(child: cells),
        Positioned.fill(child: field),
      ],
    );
    body = AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(offset: Offset(_shake.value, 0), child: child),
      child: body,
    );
    body = MergeSemantics(
      child: Stack(
        children: [
          Semantics(label: widget.semanticLabel, child: const SizedBox.shrink()),
          body,
        ],
      ),
    );
    body = Opacity(opacity: widget.enabled ? 1 : 0.5, child: body);

    final below = widget.error ?? widget.helper;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 8,
      children: [
        body,
        if (below != null)
          Semantics(
            liveRegion: invalid,
            child: Text(
              below,
              textAlign: TextAlign.center,
              style: theme.typography.textStyle(color: invalid ? c.destructive : c.muted, size: AeroTextSize.sm),
            ),
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.width,
    required this.height,
    required this.fontSize,
    required this.char,
    required this.obscure,
    required this.active,
    required this.caret,
    required this.invalid,
    required this.variant,
    required this.pulse,
    required this.reduce,
  });

  final double width;
  final double height;
  final double fontSize;
  final String? char;
  final bool obscure;
  final bool active;
  final bool caret;
  final bool invalid;
  final AeroOtpVariant variant;
  final Animation<double> pulse;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final filled = char != null;
    final edge = invalid
        ? c.destructive
        : active
        ? c.accent
        : filled
        ? c.foreground.withValues(alpha: 0.35)
        : c.border;

    final glyph = filled
        ? (obscure
              ? Container(
                  width: fontSize * 0.45,
                  height: fontSize * 0.45,
                  decoration: BoxDecoration(color: c.foreground, shape: BoxShape.circle),
                )
              : Text(
                  char!,
                  style: theme.typography
                      .textStyle(color: c.foreground)
                      .copyWith(
                        fontSize: fontSize,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                  textScaler: TextScaler.noScaling,
                ))
        : null;

    final content = Center(
      child: glyph == null
          ? null
          : AeroAnimateIn(key: ValueKey(char), scale: 0.6, duration: theme.motion.normal, child: glyph),
    );

    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final p = active && !invalid ? pulse.value : 0.0;
        final ringAlpha = active ? 0.14 + 0.16 * p : 0.0;
        final ringColor = (invalid ? c.destructive : c.accent).withValues(alpha: invalid ? 0.18 : ringAlpha);
        final decoration = switch (variant) {
          AeroOtpVariant.boxed => BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(theme.radii.md),
            border: Border.all(color: edge, width: active || invalid ? 2 : 1),
            boxShadow: active || invalid ? [BoxShadow(color: ringColor, spreadRadius: 3)] : null,
          ),
          AeroOtpVariant.underline => BoxDecoration(
            border: Border(
              bottom: BorderSide(color: edge, width: active || invalid ? 2.5 : 1.5),
            ),
          ),
        };
        return AnimatedContainer(
          duration: reduce ? Duration.zero : theme.motion.fast,
          width: width,
          height: height,
          decoration: decoration,
          child: Stack(
            alignment: Alignment.center,
            children: [
              child!,
              if (caret)
                Opacity(
                  opacity: reduce ? 1 : 0.35 + 0.65 * (1 - p),
                  child: Container(
                    width: 2,
                    height: fontSize * 1.1,
                    decoration: BoxDecoration(
                      color: invalid ? c.destructive : c.accent,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      child: content,
    );
  }
}
