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

  runApp(ShowcaseApp(settings: settings, embedded: embedded));
  if (embedded != null) announceReady(embedded.id);
}

class ShowcaseApp extends StatelessWidget {
  const ShowcaseApp({super.key, required this.settings, this.embedded});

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
        // Embedded demos are transparent, so the docs' stage (its grid) shows behind them.
        paintBackground: embedded == null || embedded!.fullBleed,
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
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: demo.builder(context),
        ),
      ),
    );
  }
}
