import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

import 'bridge/bridge.dart';
import 'demos/demos.dart';
import 'gallery.dart';
import 'settings.dart';

void main() {
  final query = Uri.base.queryParameters;
  final settings = ValueNotifier(ShowcaseSettings.fromQuery(query));
  final embedded = query['embed'] == '1' ? demoById(query['demo']) : null;

  if (embedded != null) {
    listenToDocs((data) {
      final theme = themeFromMessage(data);
      if (theme != null) {
        settings.value = settings.value.copyWith(mode: theme == 'dark' ? AeroThemeMode.dark : AeroThemeMode.light);
      }
    });
  }

  runApp(ShowcaseApp(settings: settings, embedded: embedded, safeArea: embedded == null ? EdgeInsets.zero : safeAreaFromQuery(query['safe'])));
  if (embedded != null) announceReady(embedded.id);
}

/// `?safe=62,34`: the space a phone frame around the preview needs clear at the
/// top and bottom, which a browser cannot report.
EdgeInsets safeAreaFromQuery(String? value) {
  final parts = (value ?? '').split(',').map(double.tryParse).toList();
  if (parts.length != 2 || parts.any((v) => v == null || !v.isFinite || v < 0 || v > 200)) return EdgeInsets.zero;
  return EdgeInsets.only(top: parts[0]!, bottom: parts[1]!);
}

class ShowcaseApp extends StatelessWidget {
  const ShowcaseApp({super.key, required this.settings, this.embedded, this.safeArea = EdgeInsets.zero});

  /// Added to the safe area the platform reports.
  final EdgeInsets safeArea;

  final ValueNotifier<ShowcaseSettings> settings;

  /// When set, show only this demo: the docs' preview iframe.
  final Demo? embedded;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: settings,
      builder: (context, s, _) => AeroApp(
        title: 'Aero showcase',
        preset: s.aeroPreset,
        themeMode: s.mode,
        builder: safeArea == EdgeInsets.zero
            ? null
            : (context, child) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(padding: media.padding + safeArea, viewPadding: media.viewPadding + safeArea),
                  child: child!,
                );
              },
        home: embedded != null ? EmbeddedDemo(demo: embedded!) : Gallery(settings: settings),
      ),
    );
  }
}

/// One demo on a quiet stage, nothing else.
class EmbeddedDemo extends StatelessWidget {
  const EmbeddedDemo({super.key, required this.demo});

  final Demo demo;

  @override
  Widget build(BuildContext context) {
    if (demo.fullBleed) return demo.builder(context);
    return CustomPaint(
      painter: _StagePainter(AeroTheme.of(context).colors.foreground),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: demo.builder(context),
          ),
        ),
      ),
    );
  }
}

/// The docs' faint grid. Drawn here rather than by the page around the preview,
/// so glass has it to blur and bend.
class _StagePainter extends CustomPainter {
  const _StagePainter(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 40.0;
    final center = size.center(Offset.zero);
    final reach = Rect.fromCenter(center: center, width: 13 * cell, height: 9 * cell);
    canvas.saveLayer(Offset.zero & size, Paint());
    final line = Paint()..color = ink.withValues(alpha: 0.08);
    for (var x = center.dx % cell; x < size.width; x += cell) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), line);
    }
    for (var y = center.dy % cell; y < size.height; y += cell) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    // Fades out from the middle.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(reach.width / reach.height, 1);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: size.width * 2, height: size.height * 2),
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = RadialGradient(
          colors: [ink.withValues(alpha: 1), ink.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: reach.height / 2)),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StagePainter old) => old.ink != ink;
}
