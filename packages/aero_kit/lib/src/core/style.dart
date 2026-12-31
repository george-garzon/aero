// The Aero style engine.
//
// A typed style object, [AeroStyle], and a parser for utility class strings
// such as 'bg-surface rounded-2xl p-4 dark:bg-elevated'. Both produce the same
// thing; the string form is sugar over the typed one.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';
import 'tokens.dart';

// ── Values that resolve against the theme ─────────────────────────────────

/// A color: a semantic role (resolved against the theme) or a literal value.
@immutable
class AeroColor {
  const AeroColor.role(AeroColorRole this.role, [this.opacity]) : value = null;
  const AeroColor.value(Color this.value)
      : role = null,
        opacity = null;

  final AeroColorRole? role;
  final Color? value;

  /// 0–1 multiplier applied to a role's color (`bg-accent/10`).
  final double? opacity;

  static const background = AeroColor.role(AeroColorRole.background);
  static const surface = AeroColor.role(AeroColorRole.surface);
  static const elevated = AeroColor.role(AeroColorRole.elevated);
  static const foreground = AeroColor.role(AeroColorRole.foreground);
  static const muted = AeroColor.role(AeroColorRole.muted);
  static const subtle = AeroColor.role(AeroColorRole.subtle);
  static const border = AeroColor.role(AeroColorRole.border);
  static const accent = AeroColor.role(AeroColorRole.accent);
  static const onAccent = AeroColor.role(AeroColorRole.onAccent);
  static const success = AeroColor.role(AeroColorRole.success);
  static const warning = AeroColor.role(AeroColorRole.warning);
  static const destructive = AeroColor.role(AeroColorRole.destructive);
  static const onDestructive = AeroColor.role(AeroColorRole.onDestructive);
  static const chart1 = AeroColor.role(AeroColorRole.chart1);
  static const chart2 = AeroColor.role(AeroColorRole.chart2);
  static const chart3 = AeroColor.role(AeroColorRole.chart3);
  static const chart4 = AeroColor.role(AeroColorRole.chart4);
  static const chart5 = AeroColor.role(AeroColorRole.chart5);
  static const transparent = AeroColor.value(Color(0x00000000));

  AeroColor withOpacity(double opacity) =>
      role != null ? AeroColor.role(role!, opacity) : AeroColor.value(value!.withValues(alpha: value!.a * opacity));

  Color resolve(AeroColors colors) {
    if (value != null) return value!;
    final c = colors.resolve(role!);
    return opacity == null ? c : c.withValues(alpha: c.a * opacity!);
  }

  @override
  bool operator ==(Object other) =>
      other is AeroColor && other.role == role && other.value == value && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(role, value, opacity);

  @override
  String toString() => role != null ? 'AeroColor.${role!.name}${opacity != null ? '/$opacity' : ''}' : 'AeroColor($value)';
}

/// A corner radius: a named token or logical pixels.
@immutable
class AeroCorner {
  const AeroCorner.token(AeroRadius this.token) : value = null;
  const AeroCorner.value(double this.value) : token = null;

  final AeroRadius? token;
  final double? value;

  double resolve(AeroRadii radii) => value ?? radii.resolve(token!);

  @override
  bool operator ==(Object other) => other is AeroCorner && other.token == token && other.value == value;

  @override
  int get hashCode => Object.hash(token, value);
}

/// Insets where each side may be unset, so `px-4 pt-2` merge side by side.
/// `start`/`end` follow the text direction.
@immutable
class AeroInsets {
  const AeroInsets({this.top, this.end, this.bottom, this.start});
  const AeroInsets.all(double v)
      : top = v,
        end = v,
        bottom = v,
        start = v;
  const AeroInsets.symmetric({double? horizontal, double? vertical})
      : top = vertical,
        bottom = vertical,
        start = horizontal,
        end = horizontal;

  final double? top;
  final double? end;
  final double? bottom;
  final double? start;

  AeroInsets merge(AeroInsets? o) => o == null
      ? this
      : AeroInsets(
          top: o.top ?? top,
          end: o.end ?? end,
          bottom: o.bottom ?? bottom,
          start: o.start ?? start,
        );

  EdgeInsetsDirectional resolve() =>
      EdgeInsetsDirectional.fromSTEB(start ?? 0, top ?? 0, end ?? 0, bottom ?? 0);

  @override
  bool operator ==(Object other) =>
      other is AeroInsets && other.top == top && other.end == end && other.bottom == bottom && other.start == start;

  @override
  int get hashCode => Object.hash(top, end, bottom, start);
}

// ── Conditions ────────────────────────────────────────────────────────────

/// Interaction states a style can react to with `pressed:`, `hover:`…
enum AeroState { pressed, hovered, focused, disabled, selected }

/// Minimum window widths for the `sm:`, `md:` and `lg:` variants: compact
/// phones are the base; these are large phones in landscape, tablets and desktops.
enum AeroBreakpoint {
  sm(600),
  md(840),
  lg(1200);

  const AeroBreakpoint(this.minWidth);
  final double minWidth;
}

/// When a variant applies. All set fields must match.
@immutable
class AeroCondition {
  const AeroCondition({
    this.brightness,
    this.platforms,
    this.web,
    this.breakpoint,
    this.states = const {},
  });

  final Brightness? brightness;
  final Set<TargetPlatform>? platforms;
  final bool? web;
  final AeroBreakpoint? breakpoint;
  final Set<AeroState> states;

  static const dark = AeroCondition(brightness: Brightness.dark);
  static const light = AeroCondition(brightness: Brightness.light);
  static const ios = AeroCondition(platforms: {TargetPlatform.iOS});
  static const android = AeroCondition(platforms: {TargetPlatform.android});
  static const pressed = AeroCondition(states: {AeroState.pressed});
  static const hovered = AeroCondition(states: {AeroState.hovered});
  static const focused = AeroCondition(states: {AeroState.focused});
  static const disabled = AeroCondition(states: {AeroState.disabled});
  static const selected = AeroCondition(states: {AeroState.selected});

  /// Both conditions at once (`dark:pressed:`).
  AeroCondition and(AeroCondition o) => AeroCondition(
        brightness: o.brightness ?? brightness,
        platforms: o.platforms ?? platforms,
        web: o.web ?? web,
        breakpoint: o.breakpoint ?? breakpoint,
        states: {...states, ...o.states},
      );

  bool get needsWidth => breakpoint != null;
  bool get needsStates => states.isNotEmpty;

  bool matches(AeroStyleContext c) {
    if (brightness != null && brightness != c.brightness) return false;
    if (platforms != null && !platforms!.contains(c.platform)) return false;
    if (web != null && web != c.isWeb) return false;
    if (breakpoint != null && c.width < breakpoint!.minWidth) return false;
    if (states.isNotEmpty && !c.states.containsAll(states)) return false;
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is AeroCondition &&
      other.brightness == brightness &&
      setEquals(other.platforms, platforms) &&
      other.web == web &&
      other.breakpoint == breakpoint &&
      setEquals(other.states, states);

  @override
  int get hashCode => Object.hash(brightness, web, breakpoint, Object.hashAllUnordered(states),
      platforms == null ? null : Object.hashAllUnordered(platforms!));
}

/// What a style is resolved against.
@immutable
class AeroStyleContext {
  const AeroStyleContext({
    required this.theme,
    this.width = 0,
    this.states = const {},
    this.isWeb = kIsWeb,
  });

  final AeroThemeData theme;
  final double width;
  final Set<AeroState> states;
  final bool isWeb;

  Brightness get brightness => theme.brightness;
  TargetPlatform get platform => theme.platform;
}

// ── The style ─────────────────────────────────────────────────────────────

/// A typed, mergeable description of how a box or a piece of text looks.
///
/// Every field is optional: unset fields fall through to whatever the style
/// is merged onto. Build one directly, or parse a class string with
/// [AeroStyle.parse].
@immutable
class AeroStyle {
  const AeroStyle({
    this.padding,
    this.margin,
    this.gap,
    this.direction,
    this.mainAxisAlignment,
    this.crossAxisAlignment,
    this.flex,
    this.width,
    this.height,
    this.minWidth,
    this.minHeight,
    this.maxWidth,
    this.maxHeight,
    this.background,
    this.foreground,
    this.borderColor,
    this.borderWidth,
    this.radius,
    this.elevation,
    this.opacity,
    this.clip,
    this.animate,
    this.glass,
    this.textSize,
    this.fontWeight,
    this.display,
    this.textAlign,
    this.letterSpacing,
    this.lineHeight,
    this.tabularFigures,
    this.uppercase,
    this.italic,
    this.maxLines,
    this.variants = const [],
  });

  static const AeroStyle empty = AeroStyle();

  final AeroInsets? padding;
  final AeroInsets? margin;

  /// Space between children, in logical pixels.
  final double? gap;

  /// Children run along this axis. Defaults to vertical.
  final Axis? direction;
  final MainAxisAlignment? mainAxisAlignment;
  final CrossAxisAlignment? crossAxisAlignment;

  /// Inside a box, share the remaining space with this weight (`flex-1`).
  final int? flex;

  /// Logical pixels; [double.infinity] fills the parent (`w-full`).
  final double? width;
  final double? height;
  final double? minWidth;
  final double? minHeight;
  final double? maxWidth;
  final double? maxHeight;

  final AeroColor? background;

  /// Text and icon color for the box's content.
  final AeroColor? foreground;
  final AeroColor? borderColor;
  final double? borderWidth;
  final AeroCorner? radius;
  final AeroElevation? elevation;
  final double? opacity;

  /// Clip children to the rounded shape (`overflow-hidden`).
  final bool? clip;

  /// Animate changes of background, border, radius and padding (`transition`).
  final bool? animate;

  /// Render the box as frosted glass (`glass`, `glass-clear`, `glass-thin`,
  /// `glass-thick`).
  /// A `bg-*` color tints the glass; borders and shadows come from the glass.
  final AeroGlassMaterial? glass;

  final AeroTextSize? textSize;
  final FontWeight? fontWeight;

  /// Use the display family (`font-display`).
  final bool? display;
  final TextAlign? textAlign;

  /// In ems, like CSS (`tracking-tight` is -0.02).
  final double? letterSpacing;

  /// Line height as a multiple of the font size.
  final double? lineHeight;
  final bool? tabularFigures;
  final bool? uppercase;
  final bool? italic;
  final int? maxLines;

  /// Conditional styles, applied in order after the unconditional fields.
  final List<AeroVariant> variants;

  /// Whether any variant depends on the window width or interaction states.
  bool get needsWidth => variants.any((v) => v.condition.needsWidth || v.style.needsWidth);
  bool get needsStates => variants.any((v) => v.condition.needsStates || v.style.needsStates);

  /// [other]'s set fields win. Variants are concatenated, [other]'s last.
  AeroStyle merge(AeroStyle? other) {
    if (other == null || identical(other, empty)) return this;
    if (identical(this, empty)) return other;
    return AeroStyle(
      padding: padding == null ? other.padding : padding!.merge(other.padding),
      margin: margin == null ? other.margin : margin!.merge(other.margin),
      gap: other.gap ?? gap,
      direction: other.direction ?? direction,
      mainAxisAlignment: other.mainAxisAlignment ?? mainAxisAlignment,
      crossAxisAlignment: other.crossAxisAlignment ?? crossAxisAlignment,
      flex: other.flex ?? flex,
      width: other.width ?? width,
      height: other.height ?? height,
      minWidth: other.minWidth ?? minWidth,
      minHeight: other.minHeight ?? minHeight,
      maxWidth: other.maxWidth ?? maxWidth,
      maxHeight: other.maxHeight ?? maxHeight,
      background: other.background ?? background,
      foreground: other.foreground ?? foreground,
      borderColor: other.borderColor ?? borderColor,
      borderWidth: other.borderWidth ?? borderWidth,
      radius: other.radius ?? radius,
      elevation: other.elevation ?? elevation,
      opacity: other.opacity ?? opacity,
      clip: other.clip ?? clip,
      animate: other.animate ?? animate,
      glass: other.glass ?? glass,
      textSize: other.textSize ?? textSize,
      fontWeight: other.fontWeight ?? fontWeight,
      display: other.display ?? display,
      textAlign: other.textAlign ?? textAlign,
      letterSpacing: other.letterSpacing ?? letterSpacing,
      lineHeight: other.lineHeight ?? lineHeight,
      tabularFigures: other.tabularFigures ?? tabularFigures,
      uppercase: other.uppercase ?? uppercase,
      italic: other.italic ?? italic,
      maxLines: other.maxLines ?? maxLines,
      variants: other.variants.isEmpty
          ? variants
          : variants.isEmpty
              ? other.variants
              : [...variants, ...other.variants],
    );
  }

  /// This style with [style] applied when [condition] holds.
  AeroStyle when(AeroCondition condition, AeroStyle style) =>
      merge(AeroStyle(variants: [AeroVariant(condition, style)]));

  /// The unconditional fields plus every variant that matches [context],
  /// flattened into one style without variants.
  AeroStyle flatten(AeroStyleContext context) {
    var out = variants.isEmpty ? this : _withoutVariants();
    for (final v in variants) {
      if (v.condition.matches(context)) out = out.merge(v.style.flatten(context));
    }
    return out;
  }

  AeroStyle _withoutVariants() => AeroStyle(
        padding: padding,
        margin: margin,
        gap: gap,
        direction: direction,
        mainAxisAlignment: mainAxisAlignment,
        crossAxisAlignment: crossAxisAlignment,
        flex: flex,
        width: width,
        height: height,
        minWidth: minWidth,
        minHeight: minHeight,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        background: background,
        foreground: foreground,
        borderColor: borderColor,
        borderWidth: borderWidth,
        radius: radius,
        elevation: elevation,
        opacity: opacity,
        clip: clip,
        animate: animate,
        glass: glass,
        textSize: textSize,
        fontWeight: fontWeight,
        display: display,
        textAlign: textAlign,
        letterSpacing: letterSpacing,
        lineHeight: lineHeight,
        tabularFigures: tabularFigures,
        uppercase: uppercase,
        italic: italic,
        maxLines: maxLines,
      );

  /// Whether any text field is set.
  bool get hasText =>
      textSize != null ||
      fontWeight != null ||
      display != null ||
      foreground != null ||
      letterSpacing != null ||
      lineHeight != null ||
      tabularFigures != null ||
      italic != null ||
      textAlign != null ||
      maxLines != null;

  /// The text style these fields describe, resolved against [theme]. Unset
  /// fields stay null so the result merges onto an inherited style.
  TextStyle textStyle(AeroThemeData theme) {
    final m = textSize == null ? null : theme.typography.metrics(textSize!);
    final size = m?.fontSize;
    final ems = letterSpacing;
    return TextStyle(
      color: foreground?.resolve(theme.colors),
      fontSize: size,
      height: lineHeight ?? m?.height,
      letterSpacing: ems != null ? ems * (size ?? 16) : m?.letterSpacing,
      fontWeight: fontWeight,
      fontStyle: italic == true ? FontStyle.italic : null,
      fontFamily: display == true ? (theme.typography.displayFamily ?? theme.typography.fontFamily) : null,
      fontFeatures: tabularFigures == true ? const [FontFeature.tabularFigures()] : null,
    );
  }

  // ── Parsing ─────────────────────────────────────────────────────────────

  /// Parses a utility class string. Results are cached.
  ///
  /// Unknown utilities are reported through [onDiagnostic] (in debug builds,
  /// a non-fatal Flutter error naming the class and the closest match) and
  /// otherwise ignored.
  static AeroStyle parse(String classes) {
    final result = analyze(classes);
    if (result.diagnostics.isNotEmpty) {
      for (final d in result.diagnostics) {
        onDiagnostic(d);
      }
    }
    return result.style;
  }

  /// Parses [classes] and returns the style with every problem found.
  static AeroStyleParseResult analyze(String classes) {
    final key = classes.trim();
    final hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit;
      return hit;
    }
    final result = _Parser(key).parse();
    _cache[key] = result;
    if (_cache.length > cacheSize) _cache.remove(_cache.keys.first);
    return result;
  }

  /// How many parsed class strings are kept.
  static int cacheSize = 512;
  static final LinkedHashMap<String, AeroStyleParseResult> _cache = LinkedHashMap();

  /// Clears the parse cache (for tests and hot reload of custom utilities).
  static void clearCache() => _cache.clear();

  /// Called once per problem in a parsed class string. Replace it to make
  /// unknown utilities throw in tests, or to silence them.
  static void Function(AeroStyleDiagnostic diagnostic) onDiagnostic = _reportOnce;

  static final Set<String> _reported = {};

  static void _reportOnce(AeroStyleDiagnostic d) {
    if (!kDebugMode || !_reported.add(d.token)) return;
    FlutterError.reportError(FlutterErrorDetails(
      exception: d,
      library: 'aero style',
      context: ErrorDescription('while parsing Aero utility classes'),
      silent: false,
    ));
  }
}

/// A style that applies under a condition.
@immutable
class AeroVariant {
  const AeroVariant(this.condition, this.style);
  final AeroCondition condition;
  final AeroStyle style;
}

/// A problem with one utility class.
@immutable
class AeroStyleDiagnostic {
  const AeroStyleDiagnostic(this.token, this.message, [this.suggestion]);

  /// The class as written, variants included.
  final String token;
  final String message;
  final String? suggestion;

  @override
  String toString() =>
      'Aero: "$token": $message${suggestion != null ? ' Did you mean "$suggestion"?' : ''}';
}

/// What [AeroStyle.analyze] found.
@immutable
class AeroStyleParseResult {
  const AeroStyleParseResult(this.style, this.diagnostics);
  final AeroStyle style;
  final List<AeroStyleDiagnostic> diagnostics;
}

// ── Parser ────────────────────────────────────────────────────────────────

/// Every utility name the parser knows, for suggestions and documentation.
const List<String> aeroUtilityExamples = [
  'p-4', 'px-4', 'py-2', 'pt-2', 'pb-2', 'ps-2', 'pe-2', 'pl-2', 'pr-2',
  'm-4', 'mx-4', 'my-2', 'mt-2', 'mb-2', 'ms-2', 'me-2', 'ml-2', 'mr-2', 'gap-2',
  'row', 'col', 'flex-row', 'flex-col', 'center',
  'items-start', 'items-center', 'items-end', 'items-stretch', 'items-baseline',
  'justify-start', 'justify-center', 'justify-end', 'justify-between',
  'justify-around', 'justify-evenly', 'flex-1',
  'w-full', 'h-full', 'w-10', 'h-10', 'h-px', 'size-10', 'min-w-0', 'min-h-11', 'max-w-96', 'max-h-96',
  'bg-background', 'bg-surface', 'bg-elevated', 'bg-subtle', 'bg-accent', 'bg-accent/10',
  'bg-success', 'bg-warning', 'bg-destructive', 'bg-transparent', 'bg-[#0EA5E9]',
  'text-foreground', 'text-muted', 'text-accent', 'text-on-accent', 'text-success',
  'text-warning', 'text-destructive', 'text-on-destructive', 'text-white', 'text-black',
  'border', 'border-2', 'border-border', 'border-accent',
  'rounded', 'rounded-none', 'rounded-sm', 'rounded-md', 'rounded-lg', 'rounded-xl',
  'rounded-2xl', 'rounded-3xl', 'rounded-full', 'rounded-[12]',
  'shadow', 'shadow-sm', 'shadow-md', 'shadow-lg', 'shadow-none',
  'opacity-50', 'overflow-hidden', 'transition', 'glass', 'glass-clear', 'glass-thin', 'glass-thick',
  'text-xs', 'text-sm', 'text-base', 'text-lg', 'text-xl', 'text-2xl', 'text-3xl',
  'text-4xl', 'text-5xl', 'text-left', 'text-center', 'text-right',
  'font-regular', 'font-medium', 'font-semibold', 'font-bold', 'font-black', 'font-display',
  'tracking-tighter', 'tracking-tight', 'tracking-normal', 'tracking-wide',
  'leading-none', 'leading-tight', 'leading-snug', 'leading-normal', 'leading-relaxed',
  'tabular-nums', 'uppercase', 'italic', 'truncate', 'line-clamp-2',
];

/// Variant prefixes the parser knows.
const List<String> aeroVariantNames = [
  'dark', 'light', 'ios', 'android', 'web', 'sm', 'md', 'lg',
  'pressed', 'hover', 'focus', 'disabled', 'selected',
];

class _Parser {
  _Parser(this.source);

  final String source;
  final List<AeroStyleDiagnostic> _problems = [];

  AeroStyleParseResult parse() {
    var base = AeroStyle.empty;
    final variants = <AeroVariant>[];
    for (final token in source.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      final parts = token.split(':');
      final utility = parts.removeLast();
      AeroCondition? condition;
      var ok = true;
      for (final v in parts) {
        final c = _variant(v);
        if (c == null) {
          _problems.add(AeroStyleDiagnostic(
              token, 'unknown variant "$v:".', _closest(v, aeroVariantNames)));
          ok = false;
          break;
        }
        condition = condition == null ? c : condition.and(c);
      }
      if (!ok) continue;
      final style = _utility(utility);
      if (style == null) {
        _problems.add(AeroStyleDiagnostic(token, 'unknown utility.',
            _closest(utility, aeroUtilityExamples)));
        continue;
      }
      if (condition == null) {
        base = base.merge(style);
      } else {
        variants.add(AeroVariant(condition, style));
      }
    }
    final style = variants.isEmpty ? base : base.merge(AeroStyle(variants: variants));
    return AeroStyleParseResult(style, List.unmodifiable(_problems));
  }

  static AeroCondition? _variant(String v) => switch (v) {
        'dark' => AeroCondition.dark,
        'light' => AeroCondition.light,
        'ios' => AeroCondition.ios,
        'android' => AeroCondition.android,
        'web' => const AeroCondition(web: true),
        'sm' => const AeroCondition(breakpoint: AeroBreakpoint.sm),
        'md' => const AeroCondition(breakpoint: AeroBreakpoint.md),
        'lg' => const AeroCondition(breakpoint: AeroBreakpoint.lg),
        'pressed' || 'active' => AeroCondition.pressed,
        'hover' => AeroCondition.hovered,
        'focus' => AeroCondition.focused,
        'disabled' => AeroCondition.disabled,
        'selected' => AeroCondition.selected,
        _ => null,
      };

  /// `4` → 16 (the 4 px grid), `0.5` → 2, `[13]` → 13 logical pixels.
  static double? _length(String v) {
    if (v.startsWith('[') && v.endsWith(']')) {
      return double.tryParse(v.substring(1, v.length - 1).replaceAll('px', ''));
    }
    if (v == 'px') return 1;
    final n = double.tryParse(v);
    if (n == null || n < 0 || n > 200) return null;
    return n * 4;
  }

  static double? _size(String v) => switch (v) {
        'full' => double.infinity,
        'auto' => null,
        _ => _length(v),
      };

  static const Map<String, AeroColorRole> _roles = {
    'background': AeroColorRole.background,
    'surface': AeroColorRole.surface,
    'elevated': AeroColorRole.elevated,
    'foreground': AeroColorRole.foreground,
    'muted': AeroColorRole.muted,
    'subtle': AeroColorRole.subtle,
    'border': AeroColorRole.border,
    'accent': AeroColorRole.accent,
    'on-accent': AeroColorRole.onAccent,
    'success': AeroColorRole.success,
    'warning': AeroColorRole.warning,
    'destructive': AeroColorRole.destructive,
    'on-destructive': AeroColorRole.onDestructive,
    'scrim': AeroColorRole.scrim,
    'chart-1': AeroColorRole.chart1,
    'chart-2': AeroColorRole.chart2,
    'chart-3': AeroColorRole.chart3,
    'chart-4': AeroColorRole.chart4,
    'chart-5': AeroColorRole.chart5,
  };

  static AeroColor? _color(String v) {
    double? opacity;
    final slash = v.lastIndexOf('/');
    if (slash > 0 && !v.startsWith('[')) {
      final o = int.tryParse(v.substring(slash + 1));
      if (o == null || o < 0 || o > 100) return null;
      opacity = o / 100;
      v = v.substring(0, slash);
    }
    AeroColor? c;
    if (_roles[v] case final role?) {
      c = AeroColor.role(role);
    } else if (v == 'white') {
      c = const AeroColor.value(Color(0xFFFFFFFF));
    } else if (v == 'black') {
      c = const AeroColor.value(Color(0xFF000000));
    } else if (v == 'transparent') {
      c = AeroColor.transparent;
    } else if (v.startsWith('[#') && v.endsWith(']')) {
      final hex = v.substring(2, v.length - 1);
      final n = int.tryParse(hex, radix: 16);
      if (n == null) return null;
      if (hex.length == 6) c = AeroColor.value(Color(0xFF000000 | n));
      if (hex.length == 8) c = AeroColor.value(Color(n));
    }
    if (c == null) return null;
    return opacity == null ? c : c.withOpacity(opacity);
  }

  static const Map<String, AeroTextSize> _textSizes = {
    'xs': AeroTextSize.xs,
    'sm': AeroTextSize.sm,
    'base': AeroTextSize.base,
    'lg': AeroTextSize.lg,
    'xl': AeroTextSize.xl,
    '2xl': AeroTextSize.xl2,
    '3xl': AeroTextSize.xl3,
    '4xl': AeroTextSize.xl4,
    '5xl': AeroTextSize.xl5,
  };

  static const Map<String, AeroRadius> _radii = {
    'none': AeroRadius.none,
    'sm': AeroRadius.sm,
    'md': AeroRadius.md,
    'lg': AeroRadius.lg,
    'xl': AeroRadius.xl,
    '2xl': AeroRadius.xl2,
    '3xl': AeroRadius.xl3,
    'full': AeroRadius.full,
  };

  static AeroStyle? _utility(String u) {
    // Exact names first.
    switch (u) {
      case 'row' || 'flex-row':
        return const AeroStyle(direction: Axis.horizontal);
      case 'col' || 'flex-col':
        return const AeroStyle(direction: Axis.vertical);
      case 'center':
        return const AeroStyle(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center);
      case 'border':
        return const AeroStyle(borderWidth: 1);
      case 'rounded':
        return const AeroStyle(radius: AeroCorner.token(AeroRadius.md));
      case 'shadow':
        return const AeroStyle(elevation: AeroElevation.md);
      case 'overflow-hidden':
        return const AeroStyle(clip: true);
      case 'transition':
        return const AeroStyle(animate: true);
      case 'glass':
        return const AeroStyle(glass: AeroGlassMaterial.regular);
      case 'glass-clear':
        return const AeroStyle(glass: AeroGlassMaterial.clear);
      case 'glass-thin':
        return const AeroStyle(glass: AeroGlassMaterial.thin);
      case 'glass-thick':
        return const AeroStyle(glass: AeroGlassMaterial.thick);
      case 'tabular-nums':
        return const AeroStyle(tabularFigures: true);
      case 'uppercase':
        return const AeroStyle(uppercase: true);
      case 'italic':
        return const AeroStyle(italic: true);
      case 'truncate':
        return const AeroStyle(maxLines: 1);
      case 'text-left':
        return const AeroStyle(textAlign: TextAlign.start);
      case 'text-center':
        return const AeroStyle(textAlign: TextAlign.center);
      case 'text-right':
        return const AeroStyle(textAlign: TextAlign.end);
    }

    final dash = u.indexOf('-');
    if (dash <= 0) return null;

    // Spacing: p-4, px-2, mt-[13], gap-3.
    final spacing = RegExp(r'^(p|px|py|pt|pr|pb|pl|ps|pe|m|mx|my|mt|mr|mb|ml|ms|me|gap)-(.+)$').firstMatch(u);
    if (spacing != null) {
      final v = _length(spacing.group(2)!);
      if (v == null) return null;
      final k = spacing.group(1)!;
      if (k == 'gap') return AeroStyle(gap: v);
      final AeroInsets insets = switch (k.substring(1)) {
        '' => AeroInsets.all(v),
        'x' => AeroInsets.symmetric(horizontal: v),
        'y' => AeroInsets.symmetric(vertical: v),
        't' => AeroInsets(top: v),
        'b' => AeroInsets(bottom: v),
        'l' || 's' => AeroInsets(start: v),
        'r' || 'e' => AeroInsets(end: v),
        _ => throw StateError('unreachable'),
      };
      return k.startsWith('p') ? AeroStyle(padding: insets) : AeroStyle(margin: insets);
    }

    // Sizing: w-full, h-10, size-12, min-h-11, max-w-[320].
    final sizing = RegExp(r'^(w|h|size|min-w|min-h|max-w|max-h)-(.+)$').firstMatch(u);
    if (sizing != null) {
      final raw = sizing.group(2)!;
      final v = _size(raw);
      if (v == null) return null;
      return switch (sizing.group(1)!) {
        'w' => AeroStyle(width: v),
        'h' => AeroStyle(height: v),
        'size' => AeroStyle(width: v, height: v),
        'min-w' => AeroStyle(minWidth: v),
        'min-h' => AeroStyle(minHeight: v),
        'max-w' => AeroStyle(maxWidth: v),
        'max-h' => AeroStyle(maxHeight: v),
        _ => null,
      };
    }

    final prefix = u.substring(0, dash);
    final rest = u.substring(dash + 1);
    switch (prefix) {
      case 'items':
        final a = switch (rest) {
          'start' => CrossAxisAlignment.start,
          'center' => CrossAxisAlignment.center,
          'end' => CrossAxisAlignment.end,
          'stretch' => CrossAxisAlignment.stretch,
          'baseline' => CrossAxisAlignment.baseline,
          _ => null,
        };
        return a == null ? null : AeroStyle(crossAxisAlignment: a);
      case 'justify':
        final a = switch (rest) {
          'start' => MainAxisAlignment.start,
          'center' => MainAxisAlignment.center,
          'end' => MainAxisAlignment.end,
          'between' => MainAxisAlignment.spaceBetween,
          'around' => MainAxisAlignment.spaceAround,
          'evenly' => MainAxisAlignment.spaceEvenly,
          _ => null,
        };
        return a == null ? null : AeroStyle(mainAxisAlignment: a);
      case 'flex':
        final n = int.tryParse(rest);
        return n == null || n < 1 || n > 12 ? null : AeroStyle(flex: n);
      case 'bg':
        final c = _color(rest);
        return c == null ? null : AeroStyle(background: c);
      case 'text':
        if (_textSizes[rest] case final size?) return AeroStyle(textSize: size);
        final c = _color(rest);
        return c == null ? null : AeroStyle(foreground: c);
      case 'border':
        final w = int.tryParse(rest);
        if (w != null) return w > 8 ? null : AeroStyle(borderWidth: w.toDouble());
        final c = _color(rest);
        return c == null ? null : AeroStyle(borderColor: c);
      case 'rounded':
        if (_radii[rest] case final r?) return AeroStyle(radius: AeroCorner.token(r));
        if (rest.startsWith('[') && rest.endsWith(']')) {
          final v = double.tryParse(rest.substring(1, rest.length - 1).replaceAll('px', ''));
          return v == null ? null : AeroStyle(radius: AeroCorner.value(v));
        }
        return null;
      case 'shadow':
        final e = switch (rest) {
          'none' => AeroElevation.none,
          'sm' => AeroElevation.sm,
          'md' => AeroElevation.md,
          'lg' => AeroElevation.lg,
          _ => null,
        };
        return e == null ? null : AeroStyle(elevation: e);
      case 'opacity':
        final n = int.tryParse(rest);
        return n == null || n < 0 || n > 100 ? null : AeroStyle(opacity: n / 100);
      case 'font':
        if (rest == 'display') return const AeroStyle(display: true);
        final w = switch (rest) {
          'light' => FontWeight.w300,
          'regular' || 'normal' => FontWeight.w400,
          'medium' => FontWeight.w500,
          'semibold' => FontWeight.w600,
          'bold' => FontWeight.w700,
          'black' => FontWeight.w900,
          _ => null,
        };
        return w == null ? null : AeroStyle(fontWeight: w);
      case 'tracking':
        final t = switch (rest) {
          'tighter' => -0.04,
          'tight' => -0.02,
          'normal' => 0.0,
          'wide' => 0.02,
          'wider' => 0.05,
          _ => null,
        };
        return t == null ? null : AeroStyle(letterSpacing: t);
      case 'leading':
        final l = switch (rest) {
          'none' => 1.0,
          'tight' => 1.2,
          'snug' => 1.35,
          'normal' => 1.5,
          'relaxed' => 1.65,
          _ => null,
        };
        return l == null ? null : AeroStyle(lineHeight: l);
      case 'line':
        final m = RegExp(r'^clamp-(\d+)$').firstMatch(rest);
        return m == null ? null : AeroStyle(maxLines: int.parse(m.group(1)!));
    }
    return null;
  }

  static String? _closest(String input, List<String> options) {
    String? best;
    var bestScore = 1 << 30;
    for (final o in options) {
      final d = _distance(input, o);
      if (d < bestScore) {
        bestScore = d;
        best = o;
      }
    }
    return bestScore <= math.max(2, input.length ~/ 3) ? best : null;
  }

  static int _distance(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      prev = cur;
    }
    return prev[b.length];
  }
}
