import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/foundation.dart';

/// What the showcase's switches control. Readable from the URL, so the docs
/// can open a preview in a given theme: `?theme=dark&preset=native&platform=android`.
@immutable
class ShowcaseSettings {
  const ShowcaseSettings({
    this.mode = AeroThemeMode.system,
    this.preset = 'minimal',
    this.platform,
  });

  factory ShowcaseSettings.fromQuery(Map<String, String> q) => ShowcaseSettings(
        mode: switch (q['theme']) {
          'light' => AeroThemeMode.light,
          'dark' => AeroThemeMode.dark,
          _ => AeroThemeMode.system,
        },
        preset: const {'native', 'logbook'}.contains(q['preset']) ? q['preset']! : 'minimal',
        platform: switch (q['platform']) {
          'ios' => TargetPlatform.iOS,
          'android' => TargetPlatform.android,
          _ => null,
        },
      );

  final AeroThemeMode mode;
  final String preset;

  /// `null`: the real platform.
  final TargetPlatform? platform;

  AeroPreset get aeroPreset {
    final p = switch (preset) {
      'native' => AeroPreset.native(platform: platform),
      'logbook' => AeroPreset.logbook(platform: platform),
      _ => AeroPreset.minimal(platform: platform),
    };
    // Apple devices have San Francisco; browsers get Inter, its closest open match.
    return kIsWeb ? p.withFont('Inter') : p;
  }

  ShowcaseSettings copyWith({AeroThemeMode? mode, String? preset, TargetPlatform? platform}) =>
      ShowcaseSettings(mode: mode ?? this.mode, preset: preset ?? this.preset, platform: platform ?? this.platform);
}
