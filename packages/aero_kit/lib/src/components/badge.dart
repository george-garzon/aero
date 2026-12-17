// AeroBadge.
//
// Installed by `aero add badge`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// What a badge says about its subject.
enum AeroBadgeVariant {
  /// Neutral metadata: a category, a count.
  neutral,

  /// Brand emphasis: "New", "Pro".
  accent,

  /// Good news: "On time", "Paid".
  success,

  /// Needs attention soon: "Delayed".
  warning,

  /// Something went wrong: "Cancelled".
  destructive,

  /// A hairline outline, for dense rows.
  outline,

  /// Frosted glass, for badges over photos and maps.
  glass,
}

/// How big a badge is. [md] is the default for labels; [sm] suits counts on
/// icons and inside tabs.
enum AeroBadgeSize { sm, md }

enum _Kind { label, count, dot }

/// A short status label: one or two words, optionally with an icon.
///
/// ```dart
/// AeroBadge('On time', variant: AeroBadgeVariant.success)
/// AeroBadge('Gate B12', icon: Icon(Icons.door_front_door_outlined))
/// AeroBadge.count(unread)            // "3", or "99+" past 99
/// AeroBadge.dot(pulse: true)         // a live indicator
/// ```
///
/// Counts and dots are solid (a filled role color with its `on` color), as
/// notification markers are; labels use a soft tint. Place either on an
/// icon's corner with [AeroBadgeAnchor].
///
/// Badges are not interactive. Screen readers read the label; pass
/// [semanticLabel] when the badge needs context ("Flight status: on time",
/// "3 unread messages"). A dot has no text, so it is silent unless you give
/// it a [semanticLabel].
class AeroBadge extends StatelessWidget {
  const AeroBadge(
    this.label, {
    super.key,
    this.variant = AeroBadgeVariant.neutral,
    this.icon,
    this.className,
    this.style,
    this.semanticLabel,
    this.size = AeroBadgeSize.md,
    this.pulse = false,
  })  : _kind = _Kind.label,
        count = null,
        max = 99;

  /// A solid count. Above [max] it reads "[max]+": `AeroBadge.count(120)` shows "99+".
  const AeroBadge.count(
    int this.count, {
    super.key,
    this.max = 99,
    this.variant = AeroBadgeVariant.destructive,
    this.size = AeroBadgeSize.md,
    this.pulse = false,
    this.className,
    this.style,
    this.semanticLabel,
  })  : assert(count >= 0),
        label = count > max ? '$max+' : '$count',
        icon = null,
        _kind = _Kind.count;

  /// A small solid dot: "something new here".
  const AeroBadge.dot({
    super.key,
    this.variant = AeroBadgeVariant.destructive,
    this.size = AeroBadgeSize.md,
    this.pulse = false,
    this.className,
    this.style,
    this.semanticLabel,
  })  : label = '',
        icon = null,
        count = null,
        max = 99,
        _kind = _Kind.dot;

  /// The text shown. For [AeroBadge.count] it is the formatted count.
  final String label;
  final AeroBadgeVariant variant;

  /// Usually an `Icon`, sized to the text.
  final Widget? icon;

  /// Utility classes over the defaults (`px-2.5 py-0.5 rounded-full text-xs`).
  final String? className;
  final AeroStyle? style;
  final String? semanticLabel;
  final AeroBadgeSize size;

  /// A soft ring that breathes out from the badge, for live or urgent
  /// states. It does not run under reduced motion.
  final bool pulse;

  /// The raw count of an [AeroBadge.count], else `null`.
  final int? count;

  /// The largest count shown in full.
  final int max;

  final _Kind _kind;

  /// Visual style per variant. Tones use a 14% tint of the role color.
  static AeroStyle variantStyle(AeroBadgeVariant v) => switch (v) {
        AeroBadgeVariant.neutral => const AeroStyle(background: AeroColor.subtle, foreground: AeroColor.foreground),
        AeroBadgeVariant.accent => const AeroStyle(
            background: AeroColor.role(AeroColorRole.accent, 0.14),
            foreground: AeroColor.accent,
          ),
        AeroBadgeVariant.success => const AeroStyle(
            background: AeroColor.role(AeroColorRole.success, 0.14),
            foreground: AeroColor.success,
          ),
        AeroBadgeVariant.warning => const AeroStyle(
            background: AeroColor.role(AeroColorRole.warning, 0.16),
            foreground: AeroColor.foreground,
          ),
        AeroBadgeVariant.destructive => const AeroStyle(
            background: AeroColor.role(AeroColorRole.destructive, 0.14),
            foreground: AeroColor.destructive,
          ),
        AeroBadgeVariant.outline => const AeroStyle(
            background: AeroColor.transparent,
            foreground: AeroColor.foreground,
            borderWidth: 1,
            borderColor: AeroColor.border,
          ),
        AeroBadgeVariant.glass => const AeroStyle(
            glass: AeroGlassMaterial.thin,
            foreground: AeroColor.foreground,
            elevation: AeroElevation.none,
          ),
      };

  /// The solid style counts and dots use: the full role color with its
  /// readable `on` color. Success and warning text is picked for contrast.
  static AeroStyle solidStyle(AeroBadgeVariant v) => switch (v) {
        AeroBadgeVariant.neutral => const AeroStyle(background: AeroColor.foreground, foreground: AeroColor.background),
        AeroBadgeVariant.accent => const AeroStyle(background: AeroColor.accent, foreground: AeroColor.onAccent),
        AeroBadgeVariant.success => const AeroStyle(background: AeroColor.success),
        AeroBadgeVariant.warning => const AeroStyle(background: AeroColor.warning),
        AeroBadgeVariant.destructive => const AeroStyle(background: AeroColor.destructive, foreground: AeroColor.onDestructive),
        AeroBadgeVariant.outline => const AeroStyle(
            background: AeroColor.surface,
            foreground: AeroColor.foreground,
            borderWidth: 1,
            borderColor: AeroColor.border,
          ),
        AeroBadgeVariant.glass => const AeroStyle(
            glass: AeroGlassMaterial.thin,
            foreground: AeroColor.foreground,
            elevation: AeroElevation.none,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final sm = size == AeroBadgeSize.sm;
    final Widget badge;
    final AeroColor? pulseColor;

    switch (_kind) {
      case _Kind.label:
        final s = resolveAeroStyle(
          context,
          base: AeroStyle(
            padding: sm
                ? const AeroInsets.symmetric(horizontal: 7, vertical: 1)
                : const AeroInsets.symmetric(horizontal: 10, vertical: 3),
            radius: const AeroCorner.token(AeroRadius.full),
            textSize: AeroTextSize.xs,
            fontWeight: FontWeight.w600,
            direction: Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.center,
            gap: sm ? 3 : 4,
            maxLines: 1,
          ).merge(variantStyle(variant)),
          className: className,
          style: style,
        );
        final fg = s.foreground?.resolve(theme.colors) ?? theme.colors.foreground;
        final textSize = theme.typography.metrics(s.textSize ?? AeroTextSize.xs).fontSize * MediaQuery.textScalerOf(context).scale(1);
        pulseColor = s.background;
        badge = Semantics(
          label: semanticLabel ?? label,
          excludeSemantics: true,
          child: buildAeroBox(context, s, children: [
            if (icon != null) IconTheme.merge(data: IconThemeData(color: fg, size: textSize * 1.15), child: icon!),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sm ? const TextStyle(fontSize: 10.5, height: 1.3) : null,
              ),
            ),
          ]),
        );
      case _Kind.count:
        final h = sm ? 16.0 : 20.0;
        final s = _solid(context, AeroStyle(
          padding: AeroInsets.symmetric(horizontal: sm ? 4 : 6),
          minWidth: h,
          minHeight: h,
          radius: const AeroCorner.token(AeroRadius.full),
          textSize: AeroTextSize.xs,
          fontWeight: FontWeight.w700,
          tabularFigures: true,
          maxLines: 1,
        ));
        pulseColor = s.background;
        badge = Semantics(
          label: semanticLabel ?? label,
          excludeSemantics: true,
          // Counts stay compact: they grow with the text setting up to 1.3×.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: buildAeroBox(
              context,
              s,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(label, maxLines: 1, style: TextStyle(fontSize: sm ? 10 : 11.5, height: 1.2)),
              ),
            ),
          ),
        );
      case _Kind.dot:
        final d = sm ? 8.0 : 10.0;
        final s = _solid(context, AeroStyle(
          width: d,
          height: d,
          radius: const AeroCorner.token(AeroRadius.full),
        ));
        pulseColor = s.background;
        final dot = buildAeroBox(context, s);
        badge = semanticLabel == null
            ? ExcludeSemantics(child: dot)
            : Semantics(label: semanticLabel, excludeSemantics: true, child: dot);
    }

    if (!pulse || aeroReduceMotion(context)) return badge;
    return _Pulse(
      color: (pulseColor ?? AeroColor.accent).resolve(theme.colors).withValues(alpha: 1),
      child: badge,
    );
  }

  AeroStyle _solid(BuildContext context, AeroStyle base) {
    var solid = solidStyle(variant);
    // Success and warning have no `on` role: pick the readable ink.
    if (solid.foreground == null) {
      final bg = solid.background!.resolve(AeroTheme.of(context).colors);
      solid = solid.merge(AeroStyle(foreground: AeroColor.value(AeroThemeData.onColor(bg))));
    }
    return resolveAeroStyle(context, base: base.merge(solid), className: className, style: style);
  }
}

/// A ring that grows from the badge's outline and fades, every 1.6 s.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = Curves.easeOutCubic.transform(_c.value);
                return Transform.scale(
                  scale: 1 + t * 0.9,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Pins a [badge] to a corner of [child], centered on the corner: a count
/// on an inbox icon, a dot on an avatar.
///
/// ```dart
/// AeroBadgeAnchor(
///   badge: AeroBadge.count(3, size: AeroBadgeSize.sm),
///   child: Icon(Icons.mail_outline),
/// )
/// ```
///
/// [alignment] picks the corner and follows the text direction; [offset]
/// nudges the badge from there (positive x moves toward the end edge). The
/// badge paints outside [child]'s bounds without changing its layout. Set
/// [showBadge] to false to hide it; it scales in with a slight overshoot and
/// out again, or switches instantly under reduced motion.
///
/// Screen readers read the child, then the badge. Give the badge a
/// [AeroBadge.semanticLabel] ("3 unread") when the number alone is unclear.
class AeroBadgeAnchor extends StatelessWidget {
  const AeroBadgeAnchor({
    super.key,
    required this.child,
    required this.badge,
    this.alignment = AlignmentDirectional.topEnd,
    this.offset = Offset.zero,
    this.showBadge = true,
  });

  final Widget child;
  final Widget badge;
  final AlignmentDirectional alignment;
  final Offset offset;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final a = alignment.resolve(Directionality.of(context));
    final reduce = aeroReduceMotion(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(
          child: Align(
            alignment: a,
            child: Transform.translate(
              offset: Offset(rtl ? -offset.dx : offset.dx, offset.dy),
              child: FractionalTranslation(
                translation: Offset(a.x * 0.5, a.y * 0.5),
                child: AnimatedScale(
                  scale: showBadge ? 1 : 0,
                  duration: reduce ? Duration.zero : const Duration(milliseconds: 320),
                  curve: showBadge ? Curves.easeOutBack : Curves.easeInCubic,
                  child: showBadge ? badge : ExcludeSemantics(child: badge),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
