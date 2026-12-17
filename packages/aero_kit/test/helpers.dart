import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// An Aero app around [child], centered, with a deterministic theme.
Widget harness(
  Widget child, {
  AeroThemeData? theme,
  bool systemReduceMotion = false,
}) {
  return AeroApp(
    theme: theme ?? AeroThemeData.minimal(platform: TargetPlatform.iOS),
    builder: systemReduceMotion
        ? (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: inner!,
            )
        : null,
    home: Center(child: child),
  );
}
