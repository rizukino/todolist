import 'dart:typed_data';

import 'image_saver.dart';

Future<SavedImage> saveImage(Uint8List bytes, String name) async => const SavedImage('Menyimpan gambar belum tersedia di perangkat ini.', ok: false);
