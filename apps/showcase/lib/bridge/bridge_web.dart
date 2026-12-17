import 'dart:js_interop';

@JS('window')
external _Window get _window;

extension type _Window(JSObject _) implements JSObject {
  external _Location get location;
  external _Window? get parent;
  external void addEventListener(String type, JSFunction listener);
  external void postMessage(JSAny? message, String targetOrigin);
}

extension type _Location(JSObject _) implements JSObject {
  external String get origin;
}

extension type _MessageEvent(JSObject _) implements JSObject {
  external String get origin;
  external JSAny? get data;
}

/// Delivers same-origin messages only.
void listenToDocs(void Function(Object? data) onMessage) {
  final own = _window.location.origin;
  _window.addEventListener(
    'message',
    ((JSObject e) {
      final event = _MessageEvent(e);
      if (event.origin != own) return;
      onMessage(event.data.dartify());
    }).toJS,
  );
}

void announceReady(String demo) {
  final parent = _window.parent;
  if (parent == null) return;
  parent.postMessage(
    {'source': 'aero-preview', 'type': 'aero:ready', 'demo': demo}.jsify(),
    _window.location.origin,
  );
}
