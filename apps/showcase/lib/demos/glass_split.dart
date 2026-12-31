import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A round glass button that parts into three, like a drop dividing. Where the
/// liquid lens is available the surfaces stay joined by a neck until they are
/// far enough apart; elsewhere they simply slide out.
class GlassSplitDemo extends StatefulWidget {
  const GlassSplitDemo({super.key});

  @override
  State<GlassSplitDemo> createState() => _GlassSplitDemoState();
}

class _GlassSplitDemoState extends State<GlassSplitDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController.unbounded(vsync: this, value: 0);
  bool open = false;
  bool saved = false;

  void toggle() {
    setState(() => open = !open);
    if (aeroReduceMotion(context)) {
      _open.value = open ? 1 : 0;
    } else {
      _open.springTo(open ? 1 : 0, AeroTheme.of(context).motion.bouncy, velocity: _open.velocity);
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, VoidCallback onPressed) => AeroIconButton(
          icon: Icon(icon),
          semanticLabel: label,
          size: AeroButtonSize.lg,
          variant: AeroButtonVariant.glass,
          onPressed: onPressed,
        );

    // An outer button, tucked under the middle one until it opens.
    Widget outer(double side, Widget child) => AnimatedBuilder(
          animation: _open,
          builder: (context, child) => Transform.translate(offset: Offset(side * 76 * _open.value, 0), child: child),
          child: IgnorePointer(
            ignoring: !open,
            child: ExcludeFocus(excluding: !open, child: ExcludeSemantics(excluding: !open, child: child)),
          ),
        );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            image: DecorationImage(image: AssetImage('assets/photos/moraine-lake.webp'), fit: BoxFit.cover),
          ),
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: AeroGlassGroup(
              merge: 36,
              child: Stack(
                alignment: const Alignment(0, 0.55),
                children: [
                  outer(-1, button(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded, saved ? 'Remove from saved' : 'Save',
                      () => setState(() => saved = !saved))),
                  outer(1, button(Icons.near_me_outlined, 'Directions', toggle)),
                  button(open ? Icons.close_rounded : Icons.more_horiz_rounded, open ? 'Close actions' : 'More actions', toggle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
