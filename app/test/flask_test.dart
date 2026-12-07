import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/water_screen.dart';

/// Hitung piksel air (biru) di gambar wadah: isinya harus sama di sudut berapa pun, termasuk terbalik.
void main() {
  testWidgets('wadah air: isi tetap sama saat diputar penuh', (t) async {
    final k = BeresTokens.forId(BeresThemeId.kalem);
    final water = waterColor(k);
    Future<int> count(double angle) async {
      final m = FlaskMotion()..angle = angle;
      final rec = PictureRecorder();
      FlaskPainter(k, level: .25, motion: m).paint(Canvas(rec), const Size(200, 200));
      final img = await rec.endRecording().toImage(200, 200);
      final bytes = (await img.toByteData())!;
      var n = 0, topHalf = 0;
      for (var i = 0; i < 200 * 200; i++) {
        final r = bytes.getUint8(i * 4), g = bytes.getUint8(i * 4 + 1), b = bytes.getUint8(i * 4 + 2);
        if ((r - (water.r * 255)).abs() < 12 && (g - (water.g * 255)).abs() < 12 && (b - (water.b * 255)).abs() < 12) {
          n++;
          if (i ~/ 200 < 100) topHalf++;
        }
      }
      return angle == pi ? topHalf : n;
    }

    late int upright, side, flipped;
    await t.runAsync(() async {
      upright = await count(0);
      side = await count(pi / 2);
      flipped = await count(pi);
    });
    expect(upright, greaterThan(1000));
    expect((side - upright).abs() / upright, lessThan(.06), reason: 'diputar 90°: isi sama');
    expect(flipped / upright, greaterThan(.85), reason: 'terbalik: air ada di separuh atas layar');
  });
}
