import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/beres_theme.dart';

/// Lapisan selebrasi di atas seluruh aplikasi:
/// Sakura = glitter (+ hujan glitter), Midnight = percikan las (+ gelombang kejut), Matcha = daun melayang.
class CelebrationLayer extends StatefulWidget {
  const CelebrationLayer({super.key, required this.child});
  final Widget child;

  static CelebrationLayerState of(BuildContext context) => context.findAncestorStateOfType<CelebrationLayerState>()!;

  @override
  State<CelebrationLayer> createState() => CelebrationLayerState();
}

class _P {
  _P(this.kind, this.x, this.y, this.vx, this.vy, this.g, this.max, {this.size = 4, this.color = Colors.white, this.phase = 0, this.rot = 0, this.vr = 0});
  final String kind;
  double x, y, vx, vy, g, rot, vr;
  final double max, size, phase;
  final Color color;
  double life = 0;
}

class CelebrationLayerState extends State<CelebrationLayer> with SingleTickerProviderStateMixin {
  final _parts = <_P>[];
  final _rng = Random();
  final _key = GlobalKey();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  static const _glitter = [Color(0xFFE5527A), Color(0xFFFFC2A1), Color(0xFFCDB8F0), Color(0xFFFFE08A), Colors.white];
  static const _leaves = [Color(0xFF5E8066), Color(0xFF9DB8A2), Color(0xFFE3A93E), Color(0xFF7E9C84)];

  /// Ledakan di posisi global [at]. [big] = semua task beres; [small] = langkah kecil.
  void burst(Offset at, {bool big = false, bool small = false}) {
    if (MediaQuery.of(context).disableAnimations) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final p = box.globalToLocal(at), size = box.size;
    final kind = BeresTokens.of(context).id;
    double r() => _rng.nextDouble();
    final n = small
        ? 10
        : big
        ? 70
        : (kind == BeresThemeId.tangguh ? 32 : 28);
    for (var i = 0; i < n; i++) {
      switch (kind) {
        case BeresThemeId.mekar:
          final a = r() * pi * 2, v = (1.2 + r() * 3.6) * (big ? 1.4 : 1);
          _parts.add(_P('g', p.dx, p.dy, cos(a) * v, sin(a) * v - 1.2, .05, 70 + r() * 60, size: 3 + r() * 5, color: _glitter[i % 5], phase: r() * 6));
        case BeresThemeId.tangguh:
          final a = -pi / 2 + (r() - .5) * 2.6, v = (4 + r() * 7) * (big ? 1.25 : 1);
          _parts.add(_P('s', p.dx, p.dy, cos(a) * v, sin(a) * v, .28, 24 + r() * 30, size: 1.2 + r() * 1.3));
        case BeresThemeId.kalem:
          final a = r() * pi * 2, v = 1 + r() * 2.6;
          _parts.add(
            _P('l', p.dx, p.dy, cos(a) * v, sin(a) * v - 1.5, .035, 90 + r() * 60, color: _leaves[i % 4], phase: r() * 6, rot: r() * 6, vr: (r() - .5) * .15),
          );
      }
    }
    if (kind == BeresThemeId.tangguh) _parts.add(_P('ring', p.dx, p.dy, 0, 0, 0, 22, size: big ? 70 : 38));
    if (big) {
      if (kind == BeresThemeId.tangguh) {
        for (final (i, fx) in [.2, .8].indexed) {
          Future.delayed(Duration(milliseconds: 140 * (i + 1)), () {
            if (mounted) burst(box.localToGlobal(Offset(size.width * fx, size.height * .35)));
          });
        }
      } else {
        for (var i = 0; i < 50; i++) {
          final x = r() * size.width, y = -10 - r() * 120, vx = (r() - .5) * .6, vy = 1 + r() * 1.8;
          _parts.add(
            kind == BeresThemeId.mekar
                ? _P('g', x, y, vx, vy, .015, 140 + r() * 60, size: 1.6 + r() * 3.4, color: _glitter[i % 5], phase: r() * 6)
                : _P('l', x, y, vx, vy, .01, 140 + r() * 60, color: _leaves[i % 3], phase: r() * 6, rot: r() * 6, vr: (r() - .5) * .1),
          );
        }
      }
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  // ---------- Combo: tugas beres beruntun dalam waktu dekat ----------

  /// Jeda maksimal antar-centang supaya masih dihitung beruntun.
  static const comboWindow = Duration(seconds: 45);
  DateTime? _lastDone;
  int _combo = 0, _comboShown = 0;
  Offset _comboAt = Offset.zero;

  int get combo => _combo;

  /// Catat satu tugas beres; mengembalikan panjang combo saat ini.
  int registerDone([DateTime? now]) {
    now ??= DateTime.now();
    _combo = _lastDone != null && now.difference(_lastDone!) <= comboWindow ? _combo + 1 : 1;
    _lastDone = now;
    return _combo;
  }

  void _showCombo(Offset at) {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    setState(() {
      _comboShown = _combo;
      _comboAt = box.globalToLocal(at);
    });
  }

  /// Bersihkan partikel, mis. saat tema berganti.
  void clear() => setState(_parts.clear);

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero ? 1.0 : ((elapsed - _last).inMicroseconds / 16667).clamp(.5, 3.0);
    _last = elapsed;
    for (final p in _parts) {
      p.life += dt;
      if (p.kind == 'ring') continue;
      p.vy += p.g * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      switch (p.kind) {
        case 'g':
          p.vx *= pow(.97, dt);
          p.vy *= pow(.98, dt);
        case 's':
          p.vx *= pow(.985, dt);
        case 'l':
          p.vx = p.vx * pow(.97, dt) + sin(p.life * .08 + p.phase) * .06 * dt;
          p.vy *= pow(.97, dt);
          p.rot += p.vr * dt;
      }
    }
    _parts.removeWhere((p) => p.life >= p.max);
    if (_parts.isEmpty) _ticker.stop();
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    key: _key,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(child: CustomPaint(painter: _Painter(_parts))),
      ),
      if (_comboShown >= 2)
        Positioned.fill(
          child: IgnorePointer(
            child: _ComboBadge(key: ValueKey('combo$_comboShown${_lastDone?.millisecondsSinceEpoch}'), count: _comboShown, at: _comboAt),
          ),
        ),
    ],
  );
}

/// Teks combo per gaya bahasa.
String comboText(BeresThemeId voice, int n) => switch (voice) {
  BeresThemeId.mekar => '$n beruntun!',
  BeresThemeId.tangguh => 'Combo x$n',
  BeresThemeId.kalem => '$n berturut-turut',
};

/// Tanda combo yang meloncat masuk di dekat centang, bertahan sebentar, lalu naik dan memudar.
class _ComboBadge extends StatelessWidget {
  const _ComboBadge({super.key, required this.count, required this.at});
  final int count;
  final Offset at;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final still = MediaQuery.of(context).disableAnimations;
    final text = comboText(k.voice, count);
    return LayoutBuilder(
      builder: (context, box) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1500),
        builder: (context, v, child) {
          if (v >= 1) return const SizedBox.shrink();
          final pop = still ? 1.0 : Motion.spring.transform((v / .22).clamp(0, 1));
          final out = ((v - .7) / .3).clamp(0.0, 1.0);
          // Di kanan, setinggi baris yang dicentang: judul tugas tetap terbaca.
          final right = max(16.0, (box.maxWidth - 560) / 2 + 16);
          return Stack(
            children: [
              Positioned(
                right: right,
                top: at.dy - 52 - (still ? 0 : out * 26),
                child: Opacity(
                  opacity: 1 - out,
                  child: Transform.scale(scale: .6 + .4 * pop, alignment: Alignment.centerRight, child: child),
                ),
              ),
            ],
          );
        },
        child: Semantics(
          liveRegion: true,
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.id == BeresThemeId.tangguh ? k.controlRadius : 999)),
              // Angka memakai font display tema; kata-katanya memakai huruf isi.
              child: Text.rich(
                TextSpan(
                  children: [
                    for (final part in RegExp(r'\d+|\D+').allMatches(text).map((m) => m[0]!))
                      TextSpan(
                        text: part,
                        style: RegExp(r'^\d+$').hasMatch(part)
                            ? k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 24 : 21, color: k.onStrong, height: 1.1)
                            : TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: k.onStrong,
                                height: 1.1,
                                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu tugas beres: catat combo, getar, letupan, dan tanda combo kalau beruntun.
/// [at] = posisi global centangnya; [allDone] = semua tugas hari ini sudah beres.
void celebrateDone(BuildContext context, Offset at, {required bool allDone}) {
  final layer = CelebrationLayer.of(context);
  final n = layer.registerDone();
  if (n >= 3) HapticFeedback.mediumImpact();
  layer.burst(at, big: allDone);
  if (n >= 2) layer._showCombo(at);
  if (n >= 3 && !allDone) {
    Future.delayed(const Duration(milliseconds: 160), () {
      if (layer.mounted) layer.burst(at, small: true);
    });
  }
}

class _Painter extends CustomPainter {
  _Painter(this.parts);
  final List<_P> parts;

  @override
  void paint(Canvas c, Size size) {
    final paint = Paint();
    for (final p in parts) {
      final t = 1 - p.life / p.max, fade = (t * 2).clamp(0.0, 1.0);
      switch (p.kind) {
        case 'ring':
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFF3C8CFF).withValues(alpha: t * .8);
          c.drawCircle(Offset(p.x, p.y), (1 - t) * p.size, paint);
        case 'g':
          final tw = .35 + .65 * sin(p.life * .25 + p.phase).abs(), s = p.size * (.6 + .4 * tw);
          paint
            ..style = PaintingStyle.fill
            ..color = p.color.withValues(alpha: fade * tw);
          c.save();
          c.translate(p.x, p.y);
          c.rotate(p.life * .03);
          c.drawPath(
            Path()
              ..moveTo(0, -s)
              ..quadraticBezierTo(0, 0, s, 0)
              ..quadraticBezierTo(0, 0, 0, s)
              ..quadraticBezierTo(0, 0, -s, 0)
              ..quadraticBezierTo(0, 0, 0, -s),
            paint,
          );
          c.restore();
        case 's':
          final col = t > .7
              ? const Color(0xFFFFF6E0)
              : t > .4
              ? const Color(0xFFFFC15E)
              : const Color(0xFFFF7A1A);
          final a = (t * 1.6).clamp(0.0, 1.0);
          final from = Offset(p.x - p.vx * 2.2, p.y - p.vy * 2.2), to = Offset(p.x, p.y);
          paint
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = p.size + 3
            ..color = const Color(0xFFFF8A2A).withValues(alpha: a * .25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
          c.drawLine(from, to, paint);
          paint
            ..maskFilter = null
            ..strokeWidth = p.size
            ..color = col.withValues(alpha: a);
          c.drawLine(from, to, paint);
        case 'l':
          paint
            ..style = PaintingStyle.fill
            ..color = p.color.withValues(alpha: fade);
          c.save();
          c.translate(p.x, p.y);
          c.rotate(p.rot);
          c.scale(.35 + .65 * cos(p.life * .12 + p.phase).abs(), 1);
          c.drawPath(
            Path()
              ..moveTo(-8, 0)
              ..quadraticBezierTo(-1, -6, 8, 0)
              ..quadraticBezierTo(-1, 6, -8, 0),
            paint,
          );
          c.drawLine(
            const Offset(-7, 0),
            const Offset(7, 0),
            Paint()
              ..color = Colors.white.withValues(alpha: .55 * fade)
              ..strokeWidth = .9,
          );
          c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
