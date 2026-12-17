/// The narrow messaging contract between the docs site and an embedded preview.
///
/// Parent → preview: `{source: 'aero-docs', type: 'aero:theme', theme: 'light' | 'dark'}`.
/// Preview → parent: `{source: 'aero-preview', type: 'aero:ready', demo: '<id>'}`.
/// Only same-origin messages of exactly this shape are accepted; nothing is evaluated.
library;

export 'bridge_stub.dart' if (dart.library.js_interop) 'bridge_web.dart';

/// Validates a message from the docs. Returns the theme, or null if the
/// message is not one we accept.
String? themeFromMessage(Object? data) {
  if (data is! Map) return null;
  if (data['source'] != 'aero-docs' || data['type'] != 'aero:theme') return null;
  final theme = data['theme'];
  return theme == 'light' || theme == 'dark' ? theme as String : null;
}
