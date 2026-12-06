import 'dart:io';

import 'package:flutter/services.dart';

import 'image_saver.dart';

const _ch = MethodChannel('beres/share');

Future<SavedImage> saveImage(Uint8List bytes, String name) async {
  if (!Platform.isAndroid) return const SavedImage('Menyimpan gambar belum tersedia di perangkat ini.', ok: false);
  try {
    final uri = await _ch.invokeMethod<String>('saveImage', {'bytes': bytes, 'name': name});
    if (uri == null) return const SavedImage('Gambar gagal disimpan. Coba lagi.', ok: false);
    return SavedImage('Tersimpan di Galeri, folder Pictures/Beres.', share: () => _ch.invokeMethod('shareImage', {'uri': uri}));
  } on PlatformException catch (e) {
    return SavedImage(e.code == 'old_android' ? 'Simpan gambar butuh Android 10 ke atas.' : 'Gambar gagal disimpan. Coba lagi.', ok: false);
  }
}
