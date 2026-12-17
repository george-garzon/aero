import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Joined button groups, a destructive outline, and tinted glass.
class ButtonGroupDemo extends StatefulWidget {
  const ButtonGroupDemo({super.key});

  @override
  State<ButtonGroupDemo> createState() => _ButtonGroupDemoState();
}

class _ButtonGroupDemoState extends State<ButtonGroupDemo> {
  int zoom = 100;
  String view = 'List';

  @override
  Widget build(BuildContext context) {
    final colors = AeroTheme.of(context).colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-5 items-stretch',
        children: [
          Center(
            child: AeroButtonGroup(
            semanticLabel: 'Zoom',
            children: [
              AeroIconButton(
                icon: const Icon(Icons.remove_rounded),
                semanticLabel: 'Zoom out',
                variant: AeroButtonVariant.ghost,
                onPressed: zoom > 50 ? () => setState(() => zoom -= 25) : null,
              ),
              AeroButton('$zoom%', variant: AeroButtonVariant.ghost, semanticLabel: 'Reset zoom', onPressed: () => setState(() => zoom = 100)),
              AeroIconButton(
                icon: const Icon(Icons.add_rounded),
                semanticLabel: 'Zoom in',
                variant: AeroButtonVariant.ghost,
                onPressed: zoom < 200 ? () => setState(() => zoom += 25) : null,
              ),
            ],
          ),
          ),
          // The selected segment is `secondary` among `ghost` ones.
          AeroButtonGroup(
            semanticLabel: 'View',
            expand: true,
            children: [
              for (final v in ['List', 'Map', 'Calendar'])
                AeroButton(
                  v,
                  variant: v == view ? AeroButtonVariant.secondary : AeroButtonVariant.ghost,
                  semanticLabel: v == view ? '$v, selected' : v,
                  onPressed: () => setState(() => view = v),
                ),
            ],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              AeroButton(
                'Delete trip',
                variant: AeroButtonVariant.outline,
                tone: AeroButtonTone.destructive,
                leading: const Icon(Icons.delete_outline_rounded),
                onPressed: () {},
              ),
              AeroButton('Edit', size: AeroButtonSize.xs, variant: AeroButtonVariant.secondary, onPressed: () {}),
            ],
          ),
          // Tinted glass over a photo-like backdrop.
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(colors: [colors.success, colors.accent, colors.warning]),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  Flexible(
                    child: AeroButton('Directions', variant: AeroButtonVariant.glass, glassTint: AeroColor.accent, onPressed: () {}),
                  ),
                  AeroIconButton(
                    icon: const Icon(Icons.favorite_border_rounded),
                    semanticLabel: 'Save',
                    variant: AeroButtonVariant.glass,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
