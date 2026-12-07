import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../domain/wellness.dart';
import '../platform/tilt.dart';
import '../theme/beres_theme.dart';
import 'widgets.dart';

/// Wadah air: lingkaran datar yang terisi segelas demi segelas. Permukaan airnya tetap datar terhadap bumi,
/// jadi ikut miring saat HP dimiringkan. Dengan "kurangi gerakan": air diam dan rata, tanpa sensor.
class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key, required this.store, required this.day});
  final BeresStore store;
  final DateTime day;

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> with SingleTickerProviderStateMixin {
  final _m = FlaskMotion();
  late final _ticker = createTicker(_tick);
  Duration _prev = Duration.zero;
  double _target = 0;
  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = context.reduceMotion;
    if (still && _moving) {
      _moving = false;
      _ticker.stop();
      stopTilt();
      _m.reset();
    } else if (!still && !_moving) {
      _moving = true;
      _prev = Duration.zero;
      _ticker.start();
      startTilt((a) => _target = a);
    }
  }

  /// Pegas per detik (tidak ikut kecepatan layar): air menyusul arah gravitasi, sedikit lewat lalu tenang.
  /// Sudut boleh berputar penuh; selisihnya selalu diambil lewat jalan terpendek.
  void _tick(Duration elapsed) {
    final dt = ((elapsed - _prev).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
    _prev = elapsed;
    final m = _m;
    final diff = atan2(sin(_target - m.angle), cos(_target - m.angle));
    m.vel += (diff * 46 - m.vel * 7.5) * dt;
    m.angle += m.vel * dt;
    m.phase = elapsed.inMicroseconds / 1e6 * 2 * pi / 2.6;
    // Ombak membesar saat HP digoyang, lalu surut perlahan.
    final want = 3.0 + min(m.vel.abs() * 4.5, 8.0);
    m.swell += (want - m.swell) * (1 - exp(-dt * (want > m.swell ? 6 : 1.6)));
    m.changed();
  }

  @override
  void dispose() {
    stopTilt();
    _ticker.dispose();
    _m.dispose();
    super.dispose();
  }

  void _add() {
    HapticFeedback.lightImpact();
    widget.store.updateBody(widget.day, (x) => x.water++);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final isToday = widget.day == widget.store.today;
    return Scaffold(
      backgroundColor: k.bg,
      appBar: AppBar(
        backgroundColor: k.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(isToday ? 'Air hari ini' : 'Air ${widget.day.day} ${bulanNama[widget.day.month - 1]}'),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final glasses = widget.store.bodyOn(widget.day).water;
          final left = waterGoal - glasses;
          return LayoutBuilder(
            builder: (context, box) {
              final side = min(box.maxWidth - 64, box.maxHeight * .55).clamp(160.0, 320.0);
              return Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: Column(
                          children: [
                            Semantics(
                              label: 'Wadah air, $glasses dari $waterGoal gelas',
                              image: true,
                              child: SizedBox.square(
                                dimension: side,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(end: glasses / waterGoal),
                                  duration: context.motion(const Duration(milliseconds: 900)),
                                  curve: Motion.spring,
                                  // Hanya kanvas yang digambar ulang tiap frame, bukan seluruh layar.
                                  builder: (_, level, _) => CustomPaint(
                                    painter: FlaskPainter(k, level: level, motion: _moving ? _m : null),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$glasses',
                                    style: k.display.copyWith(fontSize: 56, height: 1, color: k.ink),
                                  ),
                                  TextSpan(
                                    text: '  dari $waterGoal gelas',
                                    style: TextStyle(fontSize: 17, color: k.muted, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                            ),
                            const SizedBox(height: 6),
                            Text(left > 0 ? '$left gelas lagi' : 'Target hari ini tercapai', style: TextStyle(color: k.muted, fontSize: 14)),
                            const SizedBox(height: 8),
                            if (glasses > 0)
                              TextButton(
                                onPressed: () => widget.store.updateBody(widget.day, (x) => x.water--),
                                style: TextButton.styleFrom(foregroundColor: k.muted, minimumSize: const Size(44, 44)),
                                child: const Text('Kurangi segelas'),
                              )
                            else
                              const SizedBox(height: 44),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
      bottomNavigationBar: BottomAction(label: 'Tambah segelas', onPressed: _add),
    );
  }
}

/// Warna air: biru yang sedikit diwarnai tema, supaya tetap terbaca sebagai air di ketiga tema.
Color waterColor(BeresTokens k) => Color.lerp(const Color(0xFF3E9BE0), k.primary, k.isDark ? .08 : .16)!;

/// Gerak air yang berubah tiap frame (sudut gravitasi, fase ombak, tinggi ombak).
class FlaskMotion extends ChangeNotifier {
  double angle = 0, vel = 0, phase = 0, swell = 0;

  void reset() {
    angle = vel = phase = swell = 0;
    notifyListeners();
  }

  void changed() => notifyListeners();
}

/// Wadah bulat datar (tanpa bayangan): dinding tipis, air dua lapis ombak, satu garis per gelas.
/// Air digambar dalam bingkai yang diputar mengikuti gravitasi, jadi isinya tetap sama di sudut berapa pun
/// (HP dibalik = air di atas layar). Garis gelas menempel di wadah, tidak ikut berputar.
class FlaskPainter extends CustomPainter {
  FlaskPainter(this.k, {required this.level, FlaskMotion? motion}) : _motion = motion, super(repaint: motion);
  final BeresTokens k;

  /// 0 kosong, 1 penuh (target tercapai); lebih dari 1 tetap penuh.
  final double level;
  final FlaskMotion? _motion;

  @override
  void paint(Canvas canvas, Size size) {
    final angle = _motion?.angle ?? 0, phase = _motion?.phase ?? 0, swell = _motion?.swell ?? 0;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    final ri = r - r * .045;
    canvas.drawCircle(c, r, Paint()..color = k.surface);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = k.isDark ? k.line : Color.lerp(k.line, k.muted, .25)!,
    );
    final inner = Path()..addOval(Rect.fromCircle(center: c, radius: ri));
    // Penuh (target tercapai) = 92% tinggi wadah, supaya permukaan dan ombaknya tetap terlihat.
    const top = .92;

    void ticks(Color color) {
      final p = Paint()
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = color;
      for (var i = 1; i < waterGoal; i++) {
        final y = c.dy + ri - 2 * ri * top * i / waterGoal;
        final half = (i.isEven ? 13.0 : 7.0) * r / 140;
        canvas.drawLine(Offset(c.dx - half, y), Offset(c.dx + half, y), p);
      }
    }

    ticks(k.muted.withValues(alpha: .45));
    final lv = level.clamp(0.0, 1.06);
    if (lv <= 0.001) return;

    // Dalam bingkai gravitasi: permukaan selalu "datar" di y0, air di bawahnya.
    final y0 = c.dy + ri - 2 * ri * top * lv;
    final span = ri * 2;
    Path wave(double amp, double ph, double length, double drift) {
      final p = Path();
      final from = c.dx - span, to = c.dx + span;
      for (var x = from; x <= to + .1; x += 3) {
        final u = (x - from) / length * 2 * pi;
        // Dua gelombang bersilang: satu panjang, satu pendek berlawanan arah, supaya terasa cair.
        final y = y0 + amp * (sin(u + ph) * .75 + sin(u * 2.3 - ph * drift) * .25);
        x == from ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      return p
        ..lineTo(to, c.dy + span)
        ..lineTo(from, c.dy + span)
        ..close();
    }

    final water = waterColor(k);
    final back = wave(swell * 1.15, phase + pi * .8, ri * 1.4, 1.3);
    final front = wave(swell, phase, ri * 1.1, 1.7);
    canvas
      ..save()
      ..clipPath(inner)
      ..translate(c.dx, c.dy)
      ..rotate(-angle)
      ..translate(-c.dx, -c.dy)
      ..drawPath(back, Paint()..color = water.withValues(alpha: .38))
      ..drawPath(front, Paint()..color = water)
      ..clipPath(front)
      // Kembali ke bingkai wadah supaya garis gelas di dalam air tetap di tempatnya.
      ..translate(c.dx, c.dy)
      ..rotate(angle)
      ..translate(-c.dx, -c.dy);
    ticks(Colors.white.withValues(alpha: .55));
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlaskPainter o) => o.level != level || o._motion != _motion || o.k != k;
}
