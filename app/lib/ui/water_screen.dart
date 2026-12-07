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
  late final _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..addListener(_step);
  double _target = 0, _angle = 0, _vel = 0;
  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = context.reduceMotion;
    if (still && _moving) {
      _moving = false;
      _wave.stop();
      stopTilt();
      _angle = _vel = _target = 0;
    } else if (!still && !_moving) {
      _moving = true;
      _wave.repeat();
      startTilt((a) => _target = a.clamp(-.75, .75));
    }
  }

  /// Pegas sederhana: sudut air menyusul kemiringan HP, sedikit lewat lalu tenang (ombak kecil saat digoyang).
  void _step() {
    _vel = _vel * .86 + (_target - _angle) * .09;
    _angle += _vel;
  }

  @override
  void dispose() {
    stopTilt();
    _wave.dispose();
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
                                  builder: (_, level, _) => AnimatedBuilder(
                                    animation: _wave,
                                    builder: (_, _) => CustomPaint(
                                      painter: FlaskPainter(
                                        k,
                                        level: level,
                                        angle: _angle,
                                        phase: _wave.value * 2 * pi,
                                        swell: _moving ? 3.5 + min(_vel.abs() * 260, 9) : 0,
                                      ),
                                    ),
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

/// Wadah bulat datar (tanpa bayangan): dinding tipis, air dua lapis ombak, satu garis per gelas.
class FlaskPainter extends CustomPainter {
  FlaskPainter(this.k, {required this.level, this.angle = 0, this.phase = 0, this.swell = 0});
  final BeresTokens k;

  /// 0 kosong, 1 penuh (target tercapai); lebih dari 1 tetap penuh.
  final double level;

  /// Kemiringan HP (radian); permukaan air diputar balik supaya tetap datar terhadap bumi.
  final double angle;
  final double phase;

  /// Tinggi ombak (px); 0 = air diam.
  final double swell;

  @override
  void paint(Canvas canvas, Size size) {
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

    final y0 = c.dy + ri - 2 * ri * top * lv;
    Path wave(double amp, double ph, double length) {
      final p = Path();
      final from = c.dx - ri * 2, to = c.dx + ri * 2;
      for (var x = from; x <= to; x += 4) {
        final y = y0 + amp * sin((x - from) / length * 2 * pi + ph);
        x == from ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      p
        ..lineTo(to, c.dy + ri * 3)
        ..lineTo(from, c.dy + ri * 3)
        ..close();
      final m = Matrix4.identity()
        ..translateByDouble(c.dx, y0, 0, 1)
        ..rotateZ(-angle)
        ..translateByDouble(-c.dx, -y0, 0, 1);
      return p.transform(m.storage);
    }

    final water = waterColor(k);
    canvas
      ..save()
      ..clipPath(inner);
    final back = wave(swell * 1.2, phase + pi * .7, ri * 1.3);
    final front = wave(swell, phase, ri * 1.05);
    canvas
      ..drawPath(back, Paint()..color = water.withValues(alpha: .38))
      ..drawPath(front, Paint()..color = water)
      ..save()
      ..clipPath(front);
    ticks(Colors.white.withValues(alpha: .55));
    canvas
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(FlaskPainter o) => o.level != level || o.angle != angle || o.phase != phase || o.swell != swell || o.k != k;
}
