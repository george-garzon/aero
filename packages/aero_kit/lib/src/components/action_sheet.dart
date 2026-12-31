// showAeroActionSheet and AeroActionSheet: a short list of choices from the
// bottom of the screen.
//
// Installed by `aero add action-sheet` (also installs `dialog`, `button` and
// `bottom-sheet`). Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'bottom_sheet.dart';
import 'button.dart';
import 'dialog.dart';

/// Shows a set of actions from the bottom of the screen and returns the
/// chosen action's value, or `null` when it is dismissed.
///
/// ```dart
/// final choice = await showAeroActionSheet<String>(
///   context: context,
///   title: 'Share itinerary',
///   message: 'Lisbon → Tokyo · 12–26 March',
///   actions: const [
///     AeroDialogAction('Copy link', value: 'link'),
///     AeroDialogAction('Send to travel companion', value: 'send'),
///     AeroDialogAction('Stop sharing', value: 'stop', variant: AeroButtonVariant.destructive),
///   ],
///   cancel: const AeroDialogAction('Cancel'),
/// );
/// ```
///
/// Actions sit in one rounded group, with [cancel] in a separate group below
/// it. An action with the `destructive` variant is tinted with the
/// destructive color; `primary` is set in bold. Each action runs its
/// `onPressed`, then closes the sheet with its `value`.
///
/// It is an [AeroSheetRoute] underneath (see [showAeroSheet]): it springs up,
/// drags down to dismiss, and Escape, the scrim and the screen reader's
/// dismiss gesture close it. Long lists of actions scroll while the title
/// and [cancel] stay put. With [glass] (the default) the sheet is thick
/// frosted glass over a lighter scrim.
Future<T?> showAeroActionSheet<T>({
  required BuildContext context,
  String? title,
  String? message,
  required List<AeroDialogAction<T>> actions,
  AeroDialogAction<T>? cancel,
  bool glass = true,
  AeroHaptic haptic = AeroHaptic.none,
  bool useRootNavigator = true,
}) {
  return showAeroSheet<T>(
    context: context,
    glass: glass,
    semanticLabel: title ?? 'Actions',
    useRootNavigator: useRootNavigator,
    builder: (context) => AeroActionSheet<T>(
      title: title,
      message: message,
      actions: actions,
      cancel: cancel,
      glass: glass,
      haptic: haptic,
    ),
  );
}

/// The content of [showAeroActionSheet]: a header, grouped actions and a
/// separate cancel. Pressing an action pops the enclosing route with its
/// value. Use it directly inside your own [showAeroSheet] builder.
class AeroActionSheet<T> extends StatelessWidget {
  const AeroActionSheet({
    super.key,
    this.title,
    this.message,
    required this.actions,
    this.cancel,
    this.glass = true,
    this.haptic = AeroHaptic.none,
  });

  final String? title;
  final String? message;
  final List<AeroDialogAction<T>> actions;
  final AeroDialogAction<T>? cancel;

  /// Whether the sheet behind is glass; text and groups adjust for contrast.
  final bool glass;
  final AeroHaptic haptic;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final type = theme.typography;
    // Groups stand out from the sheet by a quiet fill; on glass it is a thin
    // shade, so the page still shows through.
    final groupColor = glass
        ? c.foreground.withValues(alpha: theme.isDark ? 0.08 : 0.05)
        : (theme.isDark ? c.surface : c.subtle);
    final secondary = glass ? c.foreground.withValues(alpha: 0.78) : c.muted;
    // Concentric with the sheet's own corners.
    final radius = BorderRadius.circular(glass ? 24 : theme.radii.xl);
    final divider = Container(height: 0.5, color: glass ? c.foreground.withValues(alpha: 0.12) : c.border);

    Widget group(Widget child) => ClipRRect(
      borderRadius: radius,
      child: ColoredBox(color: groupColor, child: child),
    );

    final hasHeader = title != null || message != null;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (title != null)
            Semantics(
              header: true,
              child: Text(
                title!,
                textAlign: TextAlign.center,
                style: type.textStyle(color: secondary, size: AeroTextSize.sm).copyWith(fontWeight: type.strongWeight),
              ),
            ),
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: type.textStyle(color: secondary, size: AeroTextSize.xs),
            ),
        ],
      ),
    );

    final list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) divider,
          _ActionRow<T>(action: actions[i], haptic: haptic),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Flexible(
            child: group(
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasHeader) ...[header, divider],
                  Flexible(child: SingleChildScrollView(child: list)),
                ],
              ),
            ),
          ),
          if (cancel != null) group(_ActionRow<T>(action: cancel!, haptic: haptic, isCancel: true)),
        ],
      ),
    );
  }
}

class _ActionRow<T> extends StatelessWidget {
  const _ActionRow({super.key, required this.action, required this.haptic, this.isCancel = false});

  final AeroDialogAction<T> action;
  final AeroHaptic haptic;
  final bool isCancel;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final destructive = action.variant == AeroButtonVariant.destructive;
    final strong = isCancel || action.variant == AeroButtonVariant.primary;
    final color = destructive ? c.destructive : c.accent;
    return AeroPressable(
      haptic: haptic,
      scale: 1,
      semanticLabel: action.label,
      focusRadius: BorderRadius.circular(theme.radii.xl),
      onPressed: () {
        action.onPressed?.call();
        Navigator.of(context).pop(action.value);
      },
      child: Builder(
        builder: (context) {
          final pressed =
              AeroInteraction.of(context).contains(AeroState.pressed) ||
              AeroInteraction.of(context).contains(AeroState.hovered);
          return AnimatedContainer(
            duration: aeroReduceMotion(context) ? Duration.zero : theme.motion.fast,
            constraints: BoxConstraints(minHeight: theme.minTouchTarget < 56 ? 56 : theme.minTouchTarget),
            color: pressed ? c.foreground.withValues(alpha: 0.08) : c.foreground.withValues(alpha: 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.center,
            child: ExcludeSemantics(
              child: Text(
                action.label,
                textAlign: TextAlign.center,
                style: theme.typography
                    .textStyle(color: color, size: AeroTextSize.lg)
                    .copyWith(fontWeight: strong ? theme.typography.strongWeight : FontWeight.w400),
              ),
            ),
          );
        },
      ),
    );
  }
}
