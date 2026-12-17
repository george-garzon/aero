// AeroDialog and showAeroDialog.
//
// Installed by `aero add dialog` (also installs `button`). Yours to edit.

import 'package:flutter/widgets.dart';

import '../core/glass.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'button.dart';

/// A button in an [AeroDialog]. Pressing it closes the dialog with [value]
/// after running [onPressed].
class AeroDialogAction<T> {
  const AeroDialogAction(
    this.label, {
    this.value,
    this.onPressed,
    this.variant = AeroButtonVariant.secondary,
  });

  final String label;

  /// What `showAeroDialog` returns when this action is chosen.
  final T? value;
  final VoidCallback? onPressed;
  final AeroButtonVariant variant;
}

/// Shows a modal dialog and returns the chosen action's value, or `null`
/// when it is dismissed.
///
/// ```dart
/// final cancel = await showAeroDialog<bool>(
///   context: context,
///   title: 'Cancel this trip?',
///   message: 'Your seats are released and the fare is refunded in 5–7 days.',
///   actions: const [
///     AeroDialogAction('Keep trip', value: false),
///     AeroDialogAction('Cancel trip', value: true, variant: AeroButtonVariant.destructive),
///   ],
/// );
/// ```
///
/// Escape, the scrim and the screen reader's dismiss gesture close it when
/// [dismissible]. Focus stays inside until it closes.
Future<T?> showAeroDialog<T>({
  required BuildContext context,
  String? title,
  String? message,
  Widget? content,
  List<AeroDialogAction<T>> actions = const [],
  bool dismissible = true,
  bool useRootNavigator = true,
}) {
  final theme = AeroTheme.of(context);
  return Navigator.of(context, rootNavigator: useRootNavigator).push(
    AeroDialogRoute<T>(
      scrim: theme.colors.scrim,
      dismissible: dismissible,
      builder: (context) => AeroDialog<T>(title: title, message: message, content: content, actions: actions),
    ),
  );
}

/// The route behind [showAeroDialog]: a scrim and a centered panel that
/// scales in. Under reduced motion it only fades.
class AeroDialogRoute<T> extends PopupRoute<T> {
  AeroDialogRoute({
    required this.builder,
    required this.scrim,
    this.dismissible = true,
    super.settings,
  });

  final WidgetBuilder builder;
  final Color scrim;
  final bool dismissible;

  @override
  Color? get barrierColor => scrim;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return Builder(builder: builder);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final reduce = aeroReduceMotion(context);
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
    if (reduce) return FadeTransition(opacity: fade, child: child);
    final scale = Tween<double>(begin: 1.08, end: 1).animate(
      CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic),
    );
    return FadeTransition(opacity: fade, child: ScaleTransition(scale: scale, child: child));
  }
}

/// The dialog panel: title, message or custom content, and actions, on thick
/// glass. Use it directly to build your own route.
class AeroDialog<T> extends StatelessWidget {
  const AeroDialog({super.key, this.title, this.message, this.content, this.actions = const []});

  final String? title;
  final String? message;
  final Widget? content;
  final List<AeroDialogAction<T>> actions;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final media = MediaQuery.of(context);
    final scale = media.textScaler.scale(1);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (title != null)
          Semantics(
            header: true,
            child: Text(
              title!,
              style: theme.typography.textStyle(color: c.foreground, size: AeroTextSize.lg).copyWith(fontWeight: theme.typography.strongWeight),
            ),
          ),
        if (message != null) Text(message!, style: theme.typography.textStyle(color: c.muted, size: AeroTextSize.sm)),
        ?content,
      ],
    );

    Widget actionArea = const SizedBox.shrink();
    if (actions.isNotEmpty) {
      actionArea = LayoutBuilder(builder: (context, constraints) {
        final buttons = [
          for (final a in actions)
            AeroButton(
              a.label,
              variant: a.variant,
              expand: true,
              onPressed: () {
                a.onPressed?.call();
                Navigator.of(context).pop(a.value);
              },
            ),
        ];
        // Side by side only when two short labels fit at this text size.
        final longest = actions.fold<int>(0, (m, a) => a.label.length > m ? a.label.length : m);
        final sideBySide = actions.length == 2 && scale <= 1.3 && longest * 9.0 * scale < constraints.maxWidth / 2 - 24;
        return sideBySide
            ? Row(spacing: 10, children: [for (final b in buttons) Expanded(child: b)])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: buttons.reversed.toList());
      });
    }

    final panel = AeroGlass(
      material: AeroGlassMaterial.thick,
      borderRadius: BorderRadius.circular(theme.radii.xl2),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          Flexible(child: SingleChildScrollView(child: body)),
          if (actions.isNotEmpty) actionArea,
        ],
      ),
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title ?? 'Dialog',
      child: AnimatedPadding(
        // Rises above the keyboard when content has a text field.
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        duration: const Duration(milliseconds: 120),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: panel),
            ),
          ),
        ),
      ),
    );
  }
}
