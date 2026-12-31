import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Edges soften only where there is more to scroll: a fading chip row and a
/// list that blurs at its edges.
class ScrollEdgeListsDemo extends StatelessWidget {
  const ScrollEdgeListsDemo({super.key});

  static const cities = ['Lisbon', 'Kyoto', 'Reykjavík', 'Oaxaca', 'Cape Town', 'Tbilisi', 'Hoi An', 'Valparaíso'];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4',
        children: [
          SizedBox(
            height: 44,
            child: AeroScrollEdge(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cities.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => AeroBox(
                  className: 'px-4 rounded-full bg-surface border border-border justify-center',
                  child: AeroText(cities[i], className: 'text-sm font-medium'),
                ),
              ),
            ),
          ),
          AeroCard(
            variant: AeroCardVariant.outlined,
            className: 'p-px',
            child: SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AeroTheme.of(context).radii.xl2 - 1),
                child: AeroScrollEdge(
                  effect: AeroScrollEdgeEffect.blur,
                  color: AeroColor.surface,
                  child: ListView.builder(
                    itemCount: 20,
                    itemBuilder: (context, i) => AeroBox(
                      className: 'row justify-between gap-3 px-4 py-3',
                      children: [
                        AeroText('Day ${i + 1}', className: 'font-medium'),
                        Flexible(child: AeroText(cities[i % cities.length], className: 'text-muted text-right', maxLines: 1)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
