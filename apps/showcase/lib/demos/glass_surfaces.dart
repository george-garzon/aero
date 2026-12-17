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
            // Stands in for a photo or a map: glass needs something behind it.
            const Positioned.fill(child: CustomPaint(painter: _Scenery())),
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

/// A painted sunset with hills and a flight path.
class _Scenery extends CustomPainter {
  const _Scenery();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF312E81), Color(0xFFDB2777), Color(0xFFF59E0B)],
        ).createShader(rect),
    );
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.42), size.width * 0.16, Paint()..color = const Color(0xFFFDE68A));
    final hills = Path()..moveTo(0, size.height * 0.7);
    for (var x = 0.0; x <= size.width; x += size.width / 6) {
      hills.quadraticBezierTo(x + size.width / 12, size.height * (x % 2 == 0 ? 0.58 : 0.66), x + size.width / 6, size.height * 0.68);
    }
    hills
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF1E1B4B));
    final route = Path()
      ..moveTo(size.width * 0.08, size.height * 0.5)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.18, size.width * 0.92, size.height * 0.36);
    canvas.drawPath(
      route,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_Scenery old) => false;
}
