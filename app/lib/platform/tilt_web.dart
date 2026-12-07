import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';

JSFunction? _listener;

/// Browser HP: devicemotion.accelerationIncludingGravity, sama seperti sensor gravitasi Android (putar penuh).
Future<bool> start(void Function(double radians) on) async {
  stopSync();
  void handle(JSObject e) {
    final g = e.getProperty<JSObject?>('accelerationIncludingGravity'.toJS);
    final x = g?.getProperty<JSNumber?>('x'.toJS)?.toDartDouble, y = g?.getProperty<JSNumber?>('y'.toJS)?.toDartDouble;
    if (x == null || y == null || x * x + y * y < 2.5 * 2.5) return;
    on(atan2(-x, y));
  }

  _listener = handle.toJS;
  globalContext.callMethod('addEventListener'.toJS, 'devicemotion'.toJS, _listener);
  return true;
}

void stopSync() {
  if (_listener == null) return;
  globalContext.callMethod('removeEventListener'.toJS, 'devicemotion'.toJS, _listener);
  _listener = null;
}

Future<void> stop() async => stopSync();
