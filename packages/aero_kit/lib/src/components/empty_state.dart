// AeroEmptyState: what a screen shows when there is nothing to show yet.
//
// Installed by `aero add empty-state`. Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// How an empty state sits on the page.
enum AeroEmptyStateVariant {
  /// No container: fills an empty screen or list.
  plain,

  /// A bordered surface: an empty section among others.
  card,

  /// Something failed to load. The icon takes the destructive color.
  error,
}

/// An icon, a title, a sentence and a way forward, for an empty list, a
/// first run or a failed load.
///
/// ```dart
/// AeroEmptyState(
///   icon: const Icon(Icons.luggage_rounded),
///   title: 'No trips yet',
///   description: 'Trips you book or import appear here.',
///   action: AeroButton('Plan a trip', onPressed: planTrip),
///   secondaryAction: AeroButton('Import booking', variant: AeroButtonVariant.ghost, onPressed: importBooking),
/// )
/// ```
///
/// The title is announced as a header. Given a bounded height, the content
/// centers in it and scrolls when it does not fit (large text, landscape);
/// with unbounded height it is as tall as its content. The icon and text
/// rise in once when first built; under reduced motion they only fade.
class AeroEmptyState extends StatelessWidget {
  const AeroEmptyState({
    super.key,
    required this.title,
    this.icon,
    this.description,
    this.action,
    this.secondaryAction,
    this.variant = AeroEmptyStateVariant.plain,
    this.animateIn = true,
    this.className,
    this.style,
  });

  final String title;

  /// Usually an `Icon`; shown in a soft circle.
  final Widget? icon;
  final String? description;

  /// The main way forward, usually an `AeroButton`.
  final Widget? action;

  /// A quieter alternative, usually a ghost `AeroButton`.
  final Widget? secondaryAction;
  final AeroEmptyStateVariant variant;
  final bool animateIn;
  final String? className;
  final AeroStyle? style;

  /// Visual style per variant.
  static AeroStyle variantStyle(AeroEmptyStateVariant v) => switch (v) {
    AeroEmptyStateVariant.plain ||
    AeroEmptyStateVariant.error => const AeroStyle(padding: AeroInsets.symmetric(horizontal: 24, vertical: 32)),
    AeroEmptyStateVariant.card => const AeroStyle(
      background: AeroColor.surface,
      borderWidth: 1,
      borderColor: AeroColor.border,
      radius: AeroCorner.token(AeroRadius.xl2),
      padding: AeroInsets.symmetric(horizontal: 24, vertical: 28),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final type = theme.typography;
    final error = variant == AeroEmptyStateVariant.error;
    final s = resolveAeroStyle(
      context,
      base: const AeroStyle(
        foreground: AeroColor.foreground,
        crossAxisAlignment: CrossAxisAlignment.center,
      ).merge(variantStyle(variant)),
      className: className,
      style: style,
    );

    Widget rise(Widget child, double slide) => animateIn ? AeroAnimateIn(slide: slide, child: child) : child;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null)
          rise(
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ExcludeSemantics(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: error ? c.destructive.withValues(alpha: 0.12) : c.subtle,
                  ),
                  alignment: Alignment.center,
                  child: IconTheme.merge(
                    data: IconThemeData(color: error ? c.destructive : c.muted, size: 28),
                    child: icon!,
                  ),
                ),
              ),
            ),
            6,
          ),
        rise(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: type
                        .textStyle(color: s.foreground?.resolve(c) ?? c.foreground, size: AeroTextSize.lg)
                        .copyWith(fontWeight: type.strongWeight),
                  ),
                ),
                if (description != null)
                  Text(
                    description!,
                    textAlign: TextAlign.center,
                    style: type.textStyle(color: c.muted, size: AeroTextSize.sm),
                  ),
              ],
            ),
          ),
          10,
        ),
        if (action != null || secondaryAction != null)
          rise(
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [?action, ?secondaryAction],
              ),
            ),
            14,
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        Widget box = buildAeroBox(context, s, child: content);
        // Fill the width when there is one, so cards line up with their neighbours.
        if (constraints.hasBoundedWidth && s.width == null) box = SizedBox(width: double.infinity, child: box);
        if (!constraints.hasBoundedHeight) return box;
        // Center in the space, and scroll when large text makes it taller.
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: box),
          ),
        );
      },
    );
  }
}
