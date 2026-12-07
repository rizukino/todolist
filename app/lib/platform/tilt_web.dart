import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';

JSFunction? _listener;

/// Browser HP: deviceorientation.gamma (derajat, kiri/kanan).
Future<bool> start(void Function(double radians) on) async {
  stopSync();
  void handle(JSObject e) {
    final g = e.getProperty<JSNumber?>('gamma'.toJS);
    if (g != null) on(g.toDartDouble * pi / 180);
  }

  _listener = handle.toJS;
  globalContext.callMethod('addEventListener'.toJS, 'deviceorientation'.toJS, _listener);
  return true;
}

void stopSync() {
  if (_listener == null) return;
  globalContext.callMethod('removeEventListener'.toJS, 'deviceorientation'.toJS, _listener);
  _listener = null;
}

Future<void> stop() async => stopSync();
