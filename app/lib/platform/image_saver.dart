import 'dart:typed_data';

import 'image_saver_stub.dart' if (dart.library.js_interop) 'image_saver_web.dart' if (dart.library.io) 'image_saver_io.dart' as platform;

/// Hasil menyimpan gambar: pesan untuk ditampilkan, dan cara membagikannya kalau tersedia.
class SavedImage {
  const SavedImage(this.message, {this.share, this.ok = true});
  final String message;
  final bool ok;
  final Future<void> Function()? share;
}

/// Simpan PNG [bytes]: Android ke Galeri (Pictures/Beres), web sebagai unduhan.
Future<SavedImage> saveImage(Uint8List bytes, String name) => platform.saveImage(bytes, name);
