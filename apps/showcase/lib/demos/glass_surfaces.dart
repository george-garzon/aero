import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Glass controls over a busy backdrop: buttons, a badge, a search field and
/// a card, plus the three materials side by side.
class GlassSurfacesDemo extends StatelessWidget {
  const GlassSurfacesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Any photo or map: glass needs something behind it.
            const Positioned.fill(
              child: Image(
                image: AssetImage('assets/photos/half-dome.webp'),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            // Surfaces side by side that never overlap can share one backdrop.
            AeroGlassGroup(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AeroBox(
                  className: 'gap-3',
                  children: [
                    AeroBox(
                      className: 'row items-center gap-2',
                      children: [
                        AeroIconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          semanticLabel: 'Back',
                          variant: AeroButtonVariant.glass,
                          onPressed: () {},
                        ),
                        const Expanded(child: SizedBox()),
                        const AeroBadge('Live', variant: AeroBadgeVariant.glass, icon: Icon(Icons.circle, size: 8)),
                        AeroIconButton(
                          icon: const Icon(Icons.ios_share_rounded),
                          semanticLabel: 'Share',
                          variant: AeroButtonVariant.glass,
                          onPressed: () {},
                        ),
                      ],
                    ),
                    const AeroInput.search(variant: AeroInputVariant.glass, placeholder: 'Search flights'),
                    const AeroCard(
                      variant: AeroCardVariant.glass,
                      child: AeroBox(
                        className: 'gap-1',
                        children: [
                          AeroText('Lisbon → Kyoto', className: 'text-lg font-semibold'),
                          AeroText('Gate B12 · Boarding 18:40', className: 'text-sm opacity-80'),
                        ],
                      ),
                    ),
                    const AeroBox(
                      className: 'row gap-2',
                      children: [
                        Expanded(child: _Swatch('thin', 'glass-thin')),
                        Expanded(child: _Swatch('regular', 'glass')),
                        Expanded(child: _Swatch('thick', 'glass-thick')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.classes);
  final String label;
  final String classes;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: '$classes rounded-2xl min-h-12 py-2 center',
      child: AeroText(label, className: 'text-sm font-medium'),
    );
  }
}
