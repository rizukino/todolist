import 'dart:js_interop';

@JS('fetch')
external JSPromise<_Response> _fetch(JSString url);

extension type _Response(JSObject _) implements JSObject {
  external bool get ok;
  external JSPromise<JSString> text();
}

/// Di web hanya kota pilihan; lokasi perangkat tidak dipakai.
bool get locationSupported => false;

Future<String?> fetchText(Uri u) async {
  try {
    final r = await _fetch(u.toString().toJS).toDart;
    if (!r.ok) return null;
    return (await r.text().toDart).toDart;
  } on Object {
    return null;
  }
}

Future<bool> locationGranted() async => false;
Future<bool> requestLocation() async => false;
Future<({double lat, double lon, String? place})?> deviceLocation() async => null;
