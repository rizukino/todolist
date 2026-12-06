import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../theme/beres_theme.dart';
import 'widgets.dart';

/// Warna seduhan per tema: teh sakura, teh hitam, matcha.
(Color, Color) teaColors(BeresThemeId id) => switch (id) {
  BeresThemeId.mekar => (const Color(0xFFE2809D), const Color(0xFFF4B5C6)),
  BeresThemeId.tangguh => (const Color(0xFFB9772C), const Color(0xFFE0A55B)),
  BeresThemeId.kalem => (const Color(0xFF6F9850), const Color(0xFFA6C37F)),
};

(Color, Color) _ceramic(BeresTokens k) => k.isDark ? (const Color(0xFF1C2943), const Color(0xFF3A4E74)) : (Colors.white, Color.lerp(k.line, k.ink, .28)!);

/// Badan cangkir di dalam [r]: bibir lebar di atas, dasar membulat.
Path cupPath(Rect r) {
  final cx = r.center.dx, top = r.top, bot = r.bottom, tw = r.width, bw = r.width * .7;
  return Path()
    ..moveTo(cx - tw / 2, top)
    ..cubicTo(cx - tw / 2, top + (bot - top) * .72, cx - bw / 2, bot, cx, bot)
    ..cubicTo(cx + bw / 2, bot, cx + tw / 2, top + (bot - top) * .72, cx + tw / 2, top)
    ..close();
}

/// Cangkir yang terisi seiring sesi berjalan. [level] 0..1, [t] fase uap/riak 0..1,
/// [tilt] kemiringan saat tumpah (radian), [puddle] 0..1 genangan di tatakan.
class TeaCupPainter extends CustomPainter {
  TeaCupPainter(this.k, {required this.level, this.t = 0, this.steam = false, this.tilt = 0, this.puddle = 0, this.pour = 0, this.breath});
  final BeresTokens k;
  final double level, t, tilt, puddle, pour;

  /// Jeda napas: 0 (habis menghembuskan) sampai 1 (penuh). Uapnya tinggi-rendah mengikuti napas.
  final double? breath;
  final bool steam;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final (tea, teaHi) = teaColors(k.id);
    final (body, rimLine) = _ceramic(k);
    final cx = w / 2;
    // Tatakan.
    final saucer = Rect.fromCenter(center: Offset(cx, h * .9), width: w * .8, height: h * .11);
    c.drawOval(saucer, Paint()..color = body);
    c.drawOval(
      saucer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = rimLine,
    );
    if (puddle > 0) {
      c.drawOval(
        Rect.fromCenter(center: Offset(cx + w * .26, h * .905), width: w * .34 * puddle, height: h * .05 * puddle),
        Paint()..color = tea.withValues(alpha: .85),
      );
    }

    final cup = Rect.fromLTRB(cx - w * .29, h * .24, cx + w * .29, h * .86);
    final pivot = Offset(cup.right, cup.bottom);
    final m = Matrix4.identity()
      ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
      ..rotateZ(tilt)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
    final bodyPath = cupPath(cup).transform(m.storage);

    // Uap napas: tiga gumpal yang memanjang saat tarik napas dan memendek saat menghembuskan.
    if (breath != null) {
      final b = breath!.clamp(0.0, 1.0);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + 2 * b
        ..strokeCap = StrokeCap.round
        ..color = (k.isDark ? const Color(0xFFB8C6DD) : k.muted).withValues(alpha: .22 + .38 * b);
      final len = h * (.05 + .32 * b);
      for (var i = 0; i < 3; i++) {
        final x = cx + (i - 1) * w * .12;
        final y0 = cup.top - 8;
        final sway = sin(t * pi * 2 + i) * 4;
        c.drawPath(
          Path()
            ..moveTo(x, y0)
            ..cubicTo(x - 9 + sway, y0 - len * .35, x + 9 + sway, y0 - len * .65, x + sway, y0 - len),
          p,
        );
      }
    }

    // Uap di atas bibir cangkir.
    if (steam && tilt == 0 && breath == null) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final ph = (t * 2 + i / 3) % 1;
        final x = cx + (i - 1) * w * .1;
        final y0 = cup.top - 6 - ph * h * .14;
        p.color = (k.isDark ? const Color(0xFFB8C6DD) : k.muted).withValues(alpha: .42 * sin(ph * pi));
        c.drawPath(
          Path()
            ..moveTo(x, y0)
            ..cubicTo(x - 7, y0 - 10, x + 7, y0 - 18, x, y0 - 28),
          p,
        );
      }
    }

    // Gagang.
    c.save();
    c.transform(m.storage);
    final handle = Rect.fromCircle(center: Offset(cup.right - 2, cup.top + cup.height * .36), radius: cup.height * .2);
    c.drawArc(
      handle,
      -pi / 2,
      pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..color = rimLine,
    );
    c.drawArc(
      handle,
      -pi / 2,
      pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..color = body,
    );
    c.restore();

    // Badan cangkir, lalu mulut cangkir yang sedikit lebih gelap supaya terlihat dalam.
    c.drawPath(bodyPath, Paint()..color = body);
    final mouth = Rect.fromCenter(center: Offset(cx, cup.top), width: cup.width, height: cup.height * .16);
    c
      ..save()
      ..transform(m.storage)
      ..drawOval(mouth, Paint()..color = Color.lerp(body, rimLine, .35)!)
      ..restore();

    // Isi: permukaannya selalu datar terhadap layar, walau cangkir miring.
    if (level > 0.001) {
      final inner = Rect.fromLTRB(cup.left + 5, cup.top + 7, cup.right - 5, cup.bottom - 5);
      final innerPath = cupPath(inner).transform(m.storage);
      final topY = inner.bottom - (inner.height - cup.height * .04) * level.clamp(0, 1) - (tilt * w * .1);
      c.save();
      c.clipPath(innerPath);
      final wave = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 6) {
        wave.lineTo(x, topY + sin(x / w * pi * 3 + t * pi * 8) * (steam ? 1.6 : 0));
      }
      wave
        ..lineTo(w, h)
        ..close();
      c.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [teaHi, tea],
          ).createShader(Rect.fromLTRB(0, topY, w, inner.bottom)),
      );
      c.restore();
    }

    // Garis tepi dan bibir cangkir.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = rimLine;
    c.drawPath(bodyPath, edge);
    c
      ..save()
      ..transform(m.storage)
      ..drawOval(mouth, edge)
      ..restore();

    // Aliran yang tumpah dari bibir kanan.
    if (pour > 0 && pour < 1) {
      final lip = MatrixUtils.transformPoint(m, Offset(cup.right, cup.top));
      final drop = Paint()..color = tea;
      for (var i = 0; i < 7; i++) {
        final q = (pour * 3 + i / 7) % 1;
        final p = Offset(lip.dx + 6 + q * 10, lip.dy + q * q * (h * .9 - lip.dy));
        c.drawCircle(p, 3.4 - q * 1.4, drop);
      }
    }
  }

  @override
  bool shouldRepaint(TeaCupPainter o) =>
      o.level != level || o.t != t || o.tilt != tilt || o.puddle != puddle || o.pour != pour || o.k != k || o.steam != steam || o.breath != breath;
}

/// Cangkir Fokus: terisi pelan selama sesi, beruap saat berjalan, dan tumpah kalau sesi dibatalkan.
class TeaCup extends StatefulWidget {
  const TeaCup({super.key, required this.level, required this.running, required this.spillCount, required this.spillFrom});
  final double level;
  final bool running;

  /// Bertambah setiap sesi dibatalkan; perubahan memutar animasi tumpah dari [spillFrom].
  final int spillCount;
  final double spillFrom;

  @override
  State<TeaCup> createState() => _TeaCupState();
}

class _TeaCupState extends State<TeaCup> with TickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  late final _spill = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  void _sync() {
    final still = MediaQuery.of(context).disableAnimations;
    if (widget.running && !still) {
      if (!_loop.isAnimating) _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(TeaCup old) {
    super.didUpdateWidget(old);
    _sync();
    if (widget.spillCount != old.spillCount && widget.spillFrom > .01) {
      if (MediaQuery.of(context).disableAnimations) {
        _spill.value = 1;
      } else {
        _spill.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _spill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _spill]),
      builder: (context, _) {
        final sp = _spill.value;
        final spilling = _spill.isAnimating;
        // 0–35%: miring; 25–75%: tuang; 75–100%: tegak lagi.
        double seg(double a, double b) => ((sp - a) / (b - a)).clamp(0.0, 1.0);
        final tilt = spilling ? (Curves.easeOut.transform(seg(0, .35)) - Curves.easeInOut.transform(seg(.75, 1))) * .62 : 0.0;
        final level = spilling ? widget.spillFrom * (1 - seg(.25, .7)) : widget.level;
        final puddle = spilling || _spill.value == 1 ? Curves.easeOut.transform(seg(.3, .75)) : 0.0;
        return CustomPaint(
          painter: TeaCupPainter(
            k,
            level: level,
            t: _loop.value,
            steam: widget.running,
            tilt: tilt,
            pour: spilling && sp > .25 && sp < .72 ? seg(.25, .72) : 0,
            puddle: widget.running ? 0 : puddle,
          ),
        );
      },
    );
  }
}

/// Rak seduhan: satu cangkir untuk setiap sesi Fokus 7 hari terakhir.
class TeaShelf extends StatelessWidget {
  const TeaShelf({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final from = store.today.subtract(const Duration(days: 6));
    final sessions = store.focus.where((f) => !dateOnly(f.end).isBefore(from)).toList();
    final total = sessions.fold(0, (a, f) => a + f.minutes);
    const perRow = 7, maxShown = 14;
    final shown = sessions.length > maxShown ? sessions.sublist(sessions.length - maxShown) : sessions;
    final rows = max(1, (shown.length / perRow).ceil());
    return BeresCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Rak seduhan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              if (sessions.isNotEmpty) Text('${sessions.length} cangkir, $total menit', style: TextStyle(color: k.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: sessions.isEmpty ? 'Rak kosong' : '${sessions.length} cangkir teh dari sesi fokus 7 hari terakhir',
            image: true,
            child: SizedBox(
              height: rows * 58.0,
              width: double.infinity,
              child: CustomPaint(painter: _ShelfPainter(k, [for (final f in shown) f.minutes], perRow)),
            ),
          ),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Rak masih kosong. Selesaikan satu sesi Fokus, cangkir pertamamu muncul di sini.',
                style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.35),
              ),
            )
          else if (sessions.length > maxShown)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Dan ${sessions.length - maxShown} cangkir lagi.', style: TextStyle(color: k.muted, fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}

class _ShelfPainter extends CustomPainter {
  _ShelfPainter(this.k, this.minutes, this.perRow);
  final BeresTokens k;
  final List<int> minutes;
  final int perRow;

  @override
  void paint(Canvas c, Size s) {
    final (tea, teaHi) = teaColors(k.id);
    final (body, rimLine) = _ceramic(k);
    final plank = Paint()..color = Color.lerp(k.line, k.ink, k.isDark ? .15 : .22)!;
    final rows = max(1, (minutes.length / perRow).ceil());
    final slot = s.width / perRow;
    for (var r = 0; r < rows; r++) {
      final base = 58.0 * (r + 1) - 8;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, base, s.width, 5), const Radius.circular(2)), plank);
      for (var i = 0; i < perRow; i++) {
        final idx = r * perRow + i;
        if (idx >= minutes.length) break;
        final m = minutes[idx];
        final size = m < 20
            ? .62
            : m < 40
            ? .8
            : 1.0;
        final cw = min(slot * .62, 34.0) * size, ch = 34.0 * size;
        final cx = slot * (i + .5);
        final cup = Rect.fromLTWH(cx - cw / 2 - 3, base - ch, cw, ch);
        // Gagang kecil.
        c.drawArc(
          Rect.fromCircle(center: Offset(cup.right - 1, cup.top + ch * .38), radius: ch * .2),
          -pi / 2,
          pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = rimLine,
        );
        final path = cupPath(cup);
        c.drawPath(path, Paint()..color = body);
        c.save();
        c.clipPath(cupPath(cup.deflate(2.5)));
        c.drawRect(
          Rect.fromLTRB(cup.left, cup.top + ch * .2, cup.right, cup.bottom),
          Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [teaHi, tea]).createShader(cup),
        );
        c.restore();
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = rimLine,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ShelfPainter o) => o.k != k || o.minutes.length != minutes.length;
}
