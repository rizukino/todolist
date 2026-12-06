import 'dart:js_interop';
import 'dart:typed_data';

import 'image_saver.dart';

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document.createElement')
external _Anchor _createElement(String tag);

extension type _Anchor._(JSObject _) implements JSObject {
  external set href(String v);
  external set download(String v);
  external void click();
}

/// Web: unduh sebagai file PNG.
Future<SavedImage> saveImage(Uint8List bytes, String name) async {
  try {
    final url = _createObjectUrl(_Blob([bytes.toJS].toJS, _BlobOptions(type: 'image/png')));
    _createElement('a')
      ..href = url
      ..download = '$name.png'
      ..click();
    Future.delayed(const Duration(seconds: 5), () => _revokeObjectUrl(url));
    return SavedImage('Gambar diunduh sebagai $name.png.');
  } catch (_) {
    return const SavedImage('Browser ini menolak unduhan. Buka Beres di tab sendiri, lalu coba lagi.', ok: false);
  }
}
