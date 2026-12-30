import 'dart:js_interop';

@JS('window.event')
external _Event? get _currentEvent;

extension type _Event._(JSObject _) implements JSObject {
  external void preventDefault();
}

/// Keeps the browser from acting on the event being handled right now, e.g.
/// going back a page on a horizontal trackpad slide.
void cancelBrowserDefault() => _currentEvent?.preventDefault();
