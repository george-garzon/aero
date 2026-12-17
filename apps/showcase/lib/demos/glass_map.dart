import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Glass tabs and a glass bottom sheet over a map. Drag the tabs' thumb to
/// see it turn into a lens; open the sheet to see the map through it.
class GlassMapDemo extends StatefulWidget {
  const GlassMapDemo({super.key});

  @override
  State<GlassMapDemo> createState() => _GlassMapDemoState();
}

class _GlassMapDemoState extends State<GlassMapDemo> {
  String layer = 'transit';
  String? stop;

  Future<void> chooseStop() async {
    final picked = await showAeroSheet<String>(
      context: context,
      glass: true,
      semanticLabel: 'Choose a stop',
      builder: (context) => AeroBox(
        className: 'gap-2 px-4 pb-4',
        children: [
          const AeroText('Nearby stops', className: 'text-lg font-semibold'),
          for (final s in const ['Baixa-Chiado', 'Cais do Sodré', 'Rossio'])
            AeroCard(
              variant: AeroCardVariant.filled,
              className: 'py-3',
              onPressed: () => Navigator.of(context).pop(s),
              child: AeroBox(
                className: 'row items-center gap-3',
                children: [
                  const Icon(Icons.tram_rounded),
                  Expanded(child: AeroText(s, className: 'font-medium')),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => stop = picked);
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380, maxHeight: 360),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Stands in for a real map.
            const Positioned.fill(child: CustomPaint(painter: _MapPainter())),
            Padding(
              padding: const EdgeInsets.all(14),
              child: AeroBox(
                className: 'gap-3 h-full',
                children: [
                  AeroTabs<String>(
                    glass: true,
                    value: layer,
                    onChanged: (v) => setState(() => layer = v),
                    semanticLabel: 'Map layer',
                    tabs: const [
                      AeroTab(value: 'transit', label: 'Transit'),
                      AeroTab(value: 'walk', label: 'Walk'),
                      AeroTab(value: 'bike', label: 'Bike'),
                    ],
                  ),
                  const Expanded(child: SizedBox()),
                  if (stop != null) AeroBadge('Stop: $stop', variant: AeroBadgeVariant.glass),
                  AeroButton(
                    'Choose a stop',
                    variant: AeroButtonVariant.glass,
                    expand: true,
                    leading: const Icon(Icons.place_rounded),
                    onPressed: chooseStop,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Water, parks, streets and a highlighted route.
class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEDE7DD));
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.72)
        ..quadraticBezierTo(w * 0.45, h * 0.6, w, h * 0.8)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF8EC5E8),
    );
    final park = Paint()..color = const Color(0xFFA7D7A0);
    canvas.drawRRect(RRect.fromLTRBR(w * 0.08, h * 0.22, w * 0.38, h * 0.44, const Radius.circular(18)), park);
    canvas.drawCircle(Offset(w * 0.78, h * 0.3), w * 0.1, park);
    final street = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < 6; i++) {
      canvas.drawLine(Offset(w * i / 6, 0), Offset(w * i / 6 - 20, h * 0.75), street);
    }
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(Offset(0, h * i / 5), Offset(w, h * i / 5 + 14), street);
    }
    final route = Path()
      ..moveTo(w * 0.12, h * 0.62)
      ..lineTo(w * 0.42, h * 0.48)
      ..lineTo(w * 0.58, h * 0.52)
      ..lineTo(w * 0.86, h * 0.36);
    canvas.drawPath(
      route,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF4F46E5),
    );
    canvas.drawCircle(Offset(w * 0.86, h * 0.36), 9, Paint()..color = const Color(0xFFDC2626));
  }

  @override
  bool shouldRepaint(_MapPainter old) => false;
}
