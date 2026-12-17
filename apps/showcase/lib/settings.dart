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
        preset: q['preset'] == 'native' ? 'native' : 'minimal',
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

  AeroPreset get aeroPreset =>
      preset == 'native' ? AeroPreset.native(platform: platform) : AeroPreset.minimal(platform: platform);

  ShowcaseSettings copyWith({AeroThemeMode? mode, String? preset, TargetPlatform? platform}) =>
      ShowcaseSettings(mode: mode ?? this.mode, preset: preset ?? this.preset, platform: platform ?? this.platform);
}
