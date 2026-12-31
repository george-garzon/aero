import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A reading session with a floating bar of actions: reverse the order, pause,
/// add a chapter and remove the last one. The list scrolls under the glass.
class ToolbarSessionDemo extends StatefulWidget {
  const ToolbarSessionDemo({super.key});

  @override
  State<ToolbarSessionDemo> createState() => _ToolbarSessionDemoState();
}

class _ToolbarSessionDemoState extends State<ToolbarSessionDemo> {
  List<int> chapters = [1, 2, 3, 4, 5, 6];
  int next = 7;
  bool paused = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360, maxHeight: 440),
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, 16, 16, AeroToolbar.heightOf(context, safeArea: false) + 8),
            children: [
              AeroText(paused ? 'Paused' : 'Reading now', className: 'text-sm text-muted'),
              const AeroText('Evening session', className: 'text-2xl font-bold tracking-tight pb-3'),
              for (final n in chapters)
                AeroCard(
                  key: ValueKey(n),
                  className: 'py-3 mb-2',
                  child: AeroBox(
                    className: 'row items-center gap-3',
                    children: [
                      AeroText('Chapter $n', className: 'font-medium flex-1', maxLines: 1),
                      AeroText('${10 + n * 3 % 8} pages', className: 'text-sm text-muted'),
                    ],
                  ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AeroToolbar(
              semanticLabel: 'Session',
              safeArea: false,
              actions: [
                AeroToolbarAction(
                  icon: const Icon(Icons.swap_vert_rounded),
                  label: 'Reverse order',
                  onPressed: () => setState(() => chapters = chapters.reversed.toList()),
                ),
                AeroToolbarAction(
                  icon: const Icon(Icons.pause_rounded),
                  activeIcon: const Icon(Icons.play_arrow_rounded),
                  label: 'Pause',
                  toggled: paused,
                  haptic: AeroHaptic.light,
                  onPressed: () => setState(() => paused = !paused),
                ),
                AeroToolbarAction(
                  icon: const Icon(Icons.add_rounded),
                  label: 'Add chapter',
                  tone: AeroToolbarTone.accent,
                  onPressed: () => setState(() => chapters = [...chapters, next++]),
                ),
                AeroToolbarAction(
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: 'Remove last chapter',
                  tone: AeroToolbarTone.destructive,
                  onPressed: chapters.isEmpty
                      ? null
                      : () => setState(() => chapters = chapters.sublist(0, chapters.length - 1)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
