import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/quick_parse.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'celebration.dart';
import 'home_screen.dart';
import 'task_detail_screen.dart';
import 'widgets.dart';

/// Wajah mood 1 (paling berat) sampai 5 (paling baik).
const moodIcons = [
  Icons.sentiment_very_dissatisfied_rounded,
  Icons.sentiment_dissatisfied_rounded,
  Icons.sentiment_neutral_rounded,
  Icons.sentiment_satisfied_rounded,
  Icons.sentiment_very_satisfied_rounded,
];

const _hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

Color _textStrong(BeresTokens k) => k.isDark ? k.primary : k.strong;

/// Tab Hari ini: sapaan, baris minggu, pemandangan + rencana, garis waktu tugas, mood, kutipan.
/// [day] = tanggal yang sedang dilihat (bawaan hari ini); tambah cepat ikut tanggal ini.
class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.store, required this.day, required this.onGo});
  final BeresStore store;
  final ValueNotifier<DateTime> day;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    return ValueListenableBuilder<DateTime>(
      valueListenable: day,
      builder: (context, d, _) {
        final today = store.today;
        final isToday = d == today;
        final tasks = isToday ? store.todayTasks : store.tasksOn(d);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          children: [
            _Header(store: store, onAvatar: () => onGo(4)),
            const SizedBox(height: 18),
            WeekStrip(store: store, selected: d, onSelect: (v) => day.value = v),
            const SizedBox(height: 16),
            ScenePlanCard(store: store, day: d, tasks: tasks, onFocus: () => onGo(2)),
            const SizedBox(height: 22),
            if (tasks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  isToday ? copy.emptyToday : 'Belum ada rencana di hari ini. Tulis di kolom bawah untuk menambah.',
                  style: TextStyle(color: k.muted, height: 1.45),
                ),
              )
            else
              TaskTimeline(store: store, tasks: tasks),
            if (!d.isAfter(today)) ...[const SizedBox(height: 22), MoodCard(store: store, day: d)],
            const SizedBox(height: 12),
            QuoteCard(text: copy.quoteFor(d)),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.store, required this.onAvatar});
  final BeresStore store;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final name = store.userName.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul layar = sapaan. Ketuk untuk mengisi atau mengganti nama.
              Semantics(
                button: true,
                hint: 'Ganti nama',
                child: GestureDetector(
                  onTap: () => editName(context, store),
                  child: Text(store.greeting.replaceFirst(', ', ',\n'), style: k.display.copyWith(color: k.ink, height: 1.08)),
                ),
              ),
              if (name.isEmpty)
                TextButton(
                  onPressed: () => editName(context, store),
                  style: TextButton.styleFrom(
                    foregroundColor: _textStrong(k),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 40),
                    alignment: Alignment.centerLeft,
                  ),
                  child: const Text('+ Isi namamu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _Avatar(name: name, mood: store.moodOn(store.today), onTap: onAvatar),
      ],
    );
  }
}

/// Inisial nama (atau ikon orang) dengan wajah mood hari ini di sudut; membuka tab Saya.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.mood, required this.onTap});
  final String name;
  final int? mood;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Semantics(
      button: true,
      label: 'Buka Saya${mood != null ? ', mood hari ini ${BeresCopy.of(k.voice).moods[mood! - 1]}' : ''}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 30,
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: k.tertiary.withValues(alpha: k.isDark ? .22 : .55),
                  shape: k.pill ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: k.pill ? null : BorderRadius.circular(k.radius),
                  border: Border.all(color: k.line),
                ),
                child: initials.isEmpty
                    ? Icon(Icons.person_rounded, color: k.ink, size: 24)
                    : Text(
                        initials,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: k.ink, letterSpacing: .5),
                      ),
              ),
              if (mood != null)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: k.bg, shape: BoxShape.circle),
                    child: Icon(moodIcons[mood! - 1], size: 18, color: _textStrong(k)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// Baris minggu
// ======================================================================

/// Tujuh hari dalam seminggu (Sen–Min). Pilihan ditandai bayangan yang meluncur ke tanggal yang diketuk;
/// geser ke kiri/kanan atau pakai panah untuk pindah minggu.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.store, required this.selected, required this.onSelect});
  final BeresStore store;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final today = store.today;
    final monday = DateTime(selected.year, selected.month, selected.day - (selected.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i)];
    final idx = selected.weekday - 1;
    final radius = k.pill ? 18.0 : k.radius;
    void shift(int weeks) => onSelect(DateTime(selected.year, selected.month, selected.day + 7 * weeks));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${bulanNama[days[3].month - 1]} ${days[3].year}',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: k.ink),
              ),
            ),
            if (selected != today)
              TextButton(
                onPressed: () => onSelect(today),
                style: TextButton.styleFrom(
                  foregroundColor: _textStrong(k),
                  minimumSize: const Size(44, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text('Hari ini', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            IconButton(
              tooltip: 'Minggu sebelumnya',
              onPressed: () => shift(-1),
              icon: Icon(Icons.chevron_left_rounded, color: k.muted),
            ),
            IconButton(
              tooltip: 'Minggu berikutnya',
              onPressed: () => shift(1),
              icon: Icon(Icons.chevron_right_rounded, color: k.muted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onHorizontalDragEnd: (e) {
            final v = e.primaryVelocity ?? 0;
            if (v.abs() > 250) shift(v < 0 ? 1 : -1);
          },
          child: LayoutBuilder(
            builder: (context, box) {
              final slot = box.maxWidth / 7;
              const gap = 3.0;
              final ts = MediaQuery.textScalerOf(context);
              final h = max(68.0, ts.scale(11.5) * 1.45 + ts.scale(17) * 1.45 + 26);
              return SizedBox(
                height: h,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Kartu hari yang tidak dipilih.
                    for (var i = 0; i < 7; i++)
                      Positioned(
                        left: slot * i + gap,
                        width: slot - gap * 2,
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: k.surface,
                            borderRadius: BorderRadius.circular(radius),
                            border: Border.all(color: days[i] == today ? k.primary.withValues(alpha: .6) : k.line),
                          ),
                        ),
                      ),
                    // Bayangan pilihan meluncur ke hari yang diketuk.
                    AnimatedPositioned(
                      duration: context.motion(Motion.slide),
                      curve: Motion.spring,
                      left: slot * idx + gap,
                      width: slot - gap * 2,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(radius)),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: _DayCell(store: store, day: days[i], selected: i == idx, onTap: () => onSelect(days[i])),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.store, required this.day, required this.selected, required this.onTap});
  final BeresStore store;
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final mood = store.moodOn(day);
    final open = store.hasOpenTasksOn(day);
    final fg = selected ? k.onStrong : k.ink;
    final sub = selected ? k.onStrong : k.muted;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${formatTanggal(day)}${day == store.today ? ', hari ini' : ''}${open ? ', ada tugas' : ''}'
          '${mood != null ? ', mood ${BeresCopy.of(k.voice).moods[mood - 1]}' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(k.pill ? 18 : k.radius),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedDefaultTextStyle(
                duration: context.motion(Motion.fast),
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sub, fontFamily: DefaultTextStyle.of(context).style.fontFamily),
                child: Text(_hariPendek[day.weekday - 1]),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: context.motion(Motion.fast),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                child: Text(day.day.toString().padLeft(2, '0')),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 16,
                child: mood != null
                    ? Icon(moodIcons[mood - 1], size: 16, color: selected ? k.onStrong : _textStrong(k))
                    : Center(
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(color: open ? (selected ? k.onStrong : k.primary) : Colors.transparent, shape: BoxShape.circle),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// Pemandangan + rencana
// ======================================================================

/// Kartu utama: pemandangan khas tema yang mataharinya (bulan, di Midnight) naik seiring tugas beres,
/// lalu ringkasan rencana dengan bar dan persen.
class ScenePlanCard extends StatelessWidget {
  const ScenePlanCard({super.key, required this.store, required this.day, required this.tasks, required this.onFocus});
  final BeresStore store;
  final DateTime day;
  final List<Task> tasks;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final total = tasks.length, done = tasks.where((t) => t.done).length;
    final ratio = total == 0 ? 0.0 : done / total;
    final isToday = day == store.today;
    final title = isToday ? 'Rencana hari ini' : 'Rencana ${hariNama[day.weekday - 1]}, ${day.day} ${bulanNama[day.month - 1]}';
    // Kalimat penyemangat hanya untuk hari ini; hari lain cukup hitungannya.
    final summary = total == 0
        ? 'Belum ada tugas'
        : isToday
        ? copy.progress(done, total)
        : '$done dari $total tugas selesai';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: k.surface,
        borderRadius: BorderRadius.circular(k.radius),
        border: Border.all(color: k.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            // Tumbuh sedikit kalau huruf diperbesar, supaya tombol tetap muat.
            height: 168 + max(0, MediaQuery.textScalerOf(context).scale(14) - 14) * 1.6,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: ratio),
                  duration: context.motion(const Duration(milliseconds: 1100)),
                  curve: Motion.emphasized,
                  builder: (_, v, _) => CustomPaint(painter: LandscapePainter(k, progress: v)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topLeft,
                            child: Text(
                              copy.hero,
                              style: k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 32 : 25, height: 1.05, color: k.ink),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: onFocus,
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: const Text('Mulai fokus'),
                        style: FilledButton.styleFrom(
                          backgroundColor: k.strong,
                          foregroundColor: k.onStrong,
                          minimumSize: const Size(44, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                          const SizedBox(height: 2),
                          Text(summary, style: TextStyle(color: k.muted, fontSize: 13, height: 1.35)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${(ratio * 100).round()}%',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: _textStrong(k), fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _PlanBar(done: done, total: total),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Midnight: satu ruas per misi. Tema lain: satu bar yang terisi.
class _PlanBar extends StatelessWidget {
  const _PlanBar({required this.done, required this.total});
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final all = total > 0 && done == total;
    if (k.id == BeresThemeId.tangguh && total > 0 && total <= 12) {
      return Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: AnimatedContainer(
                duration: context.motion(const Duration(milliseconds: 300)),
                height: 10,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
                decoration: BoxDecoration(color: all ? k.accent : (i < done ? k.primary : k.line), borderRadius: BorderRadius.circular(2)),
              ),
            ),
        ],
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: k.line),
            TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0 : done / total),
              duration: context.motion(const Duration(milliseconds: 600)),
              curve: Motion.emphasized,
              builder: (_, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: ColoredBox(color: k.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pemandangan yang digambar sendiri: punggung bukit berlapis, kabut, dan matahari (bulan di Midnight)
/// yang naik dari cakrawala ke puncak langit mengikuti [progress] 0..1.
class LandscapePainter extends CustomPainter {
  LandscapePainter(this.k, {required this.progress});
  final BeresTokens k;
  final double progress;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final horizon = h * .62;
    final (skyTop, skyLow, ridges, sunColor) = switch (k.id) {
      BeresThemeId.mekar => (
        const Color(0xFFFFEEF0),
        const Color(0xFFFFD6CC),
        const [Color(0xFFF5CAD6), Color(0xFFEBA9BD), Color(0xFFD9809D), Color(0xFFB85B7C)],
        k.accent,
      ),
      BeresThemeId.tangguh => (
        const Color(0xFF0E1729),
        const Color(0xFF22324F),
        const [Color(0xFF223454), Color(0xFF1A2944), Color(0xFF131F35), Color(0xFF0C1526)],
        const Color(0xFFEAF0F8),
      ),
      BeresThemeId.kalem => (
        const Color(0xFFF8F3EA),
        const Color(0xFFF3DCC1),
        const [Color(0xFFC9D4C0), Color(0xFF9DB49F), Color(0xFF5F8467), Color(0xFF2E5139)],
        k.accent,
      ),
    };
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [skyTop, skyLow],
          stops: const [.35, .85],
        ).createShader(rect),
    );

    // Bintang (Midnight) atau kelopak melayang (Sakura): posisi tetap dari angka acak berbenih.
    final rnd = Random(7);
    if (k.id == BeresThemeId.tangguh) {
      final star = Paint()..color = const Color(0xFFEAF0F8);
      for (var i = 0; i < 26; i++) {
        final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * horizon * .9);
        c.drawCircle(p, rnd.nextDouble() * 1.1 + .4, star..color = star.color.withValues(alpha: .35 + rnd.nextDouble() * .5));
      }
    }

    // Matahari/bulan naik di kanan; cahayanya lembut melingkar.
    final sunR = h * .13;
    final sun = Offset(w * .8, horizon + sunR * .6 - (horizon - sunR * 1.6) * progress);
    c.drawCircle(
      sun,
      sunR * 2.6,
      Paint()
        ..shader = RadialGradient(colors: [sunColor.withValues(alpha: .38), sunColor.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: sun, radius: sunR * 2.6)),
    );
    c.drawCircle(sun, sunR, Paint()..color = sunColor);
    if (k.id == BeresThemeId.tangguh) {
      // Bulan sabit: lingkaran langit menutup sebagian bulan.
      c.drawCircle(sun + Offset(sunR * .45, -sunR * .25), sunR * .9, Paint()..color = Color.lerp(skyTop, skyLow, (sun.dy / h).clamp(0, 1))!);
      // Garis cahaya oranye di cakrawala.
      c.drawRect(
        Rect.fromLTWH(0, horizon - 6, w, 18),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [k.accent.withValues(alpha: 0), k.accent.withValues(alpha: .28), k.accent.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, horizon - 6, w, 18)),
      );
    }

    // Empat punggung bukit, makin dekat makin gelap dan makin rendah.
    for (var layer = 0; layer < 4; layer++) {
      final base = horizon + layer * h * .085;
      final amp = h * (.13 - layer * .02);
      final path = Path()..moveTo(0, h);
      final pts = <Offset>[];
      const n = 5;
      for (var i = 0; i <= n; i++) {
        final x = w * i / n;
        final y = base - amp * (.35 + .65 * sin(i * 1.7 + layer * 2.3).abs()) * (i.isEven ? 1 : .55);
        pts.add(Offset(x, y));
      }
      path.lineTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final a = pts[i], b = pts[i + 1];
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        path.quadraticBezierTo(a.dx + (b.dx - a.dx) * .25, a.dy, mid.dx, mid.dy);
        path.quadraticBezierTo(b.dx - (b.dx - a.dx) * .25, b.dy, b.dx, b.dy);
      }
      path
        ..lineTo(w, h)
        ..close();
      c.drawPath(path, Paint()..color = ridges[layer]);
      // Kabut tipis di kaki tiap punggung bukit (bukan di Midnight).
      if (layer < 3 && k.id != BeresThemeId.tangguh) {
        final mist = Rect.fromLTWH(0, base - h * .02, w, h * .07);
        c.drawRect(
          mist,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [skyLow.withValues(alpha: 0), skyLow.withValues(alpha: .45), skyLow.withValues(alpha: 0)],
            ).createShader(mist),
        );
      }
    }

    // Matcha: baris kebun teh melengkung di bukit terdepan.
    if (k.id == BeresThemeId.kalem) {
      final row = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF3F6B4E);
      for (var i = 0; i < 3; i++) {
        final y = h * (.86 + i * .045);
        c.drawPath(
          Path()
            ..moveTo(w * .02, y + 6)
            ..quadraticBezierTo(w * .45, y - 10, w * .98, y + 4),
          row,
        );
      }
    }

    // Sakura: kelopak melayang.
    if (k.id == BeresThemeId.mekar) {
      final petal = Paint()..color = const Color(0xFFF3A6BC);
      for (var i = 0; i < 9; i++) {
        final p = Offset(w * (.35 + rnd.nextDouble() * .62), h * (.08 + rnd.nextDouble() * .6));
        c
          ..save()
          ..translate(p.dx, p.dy)
          ..rotate(rnd.nextDouble() * pi)
          ..drawOval(const Rect.fromLTWH(-4, -2.4, 8, 4.8), petal..color = petal.color.withValues(alpha: .55 + rnd.nextDouble() * .4))
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(LandscapePainter o) => o.progress != progress || o.k != k;
}

// ======================================================================
// Garis waktu tugas
// ======================================================================

/// Tugas sebagai garis waktu: lingkaran centang tersambung garis, jam di kanan.
class TaskTimeline extends StatelessWidget {
  const TaskTimeline({super.key, required this.store, required this.tasks});
  final BeresStore store;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [for (final (i, t) in tasks.indexed) _TimelineRow(store: store, task: t, first: i == 0, last: i == tasks.length - 1)],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.store, required this.task, required this.first, required this.last});
  final BeresStore store;
  final Task task;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final t = task;
    final meta = TextStyle(fontSize: 12.5, color: k.muted, height: 1.3);
    final list = store.listOf(t);
    final bits = <InlineSpan>[
      TextSpan(text: list.name),
      if (t.subtasks.isNotEmpty) TextSpan(text: ' · ${t.stepsDone} dari ${t.subtasks.length} ${itemWords(t).item}'),
      if (isShopping(t) && shoppingTotal(t) > 0) TextSpan(text: ' · ${rupiah(shoppingTotal(t))}'),
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(k.tileRadius),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TaskDetailScreen(store: store, taskId: t.id),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 44,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // Garis penghubung antarlingkaran.
                  Positioned(
                    top: first ? 22 : 0,
                    bottom: last ? null : 0,
                    height: last ? 22 : null,
                    child: Container(width: 2, color: first && last ? Colors.transparent : k.line),
                  ),
                  ColoredBox(
                    color: k.bg,
                    child: BeresCheck(
                      value: t.done,
                      label: t.title,
                      size: 22,
                      onChanged: (pos) {
                        final wasDone = t.done;
                        final allDone = store.toggleDone(t.id);
                        if (!wasDone) CelebrationLayer.of(context).burst(pos, big: allDone);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 11, bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.3,
                        fontWeight: t.done ? FontWeight.w500 : FontWeight.w700,
                        color: t.done ? k.muted : k.ink,
                        decoration: t.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(TextSpan(children: bits), style: meta),
                    if (t.isOverdue(store.today) || (!t.done && t.priority == Priority.high))
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Wrap(
                          spacing: 10,
                          children: [
                            if (t.isOverdue(store.today))
                              Text(
                                copy.late(store.daysLate(t)),
                                style: meta.copyWith(color: k.late, fontWeight: FontWeight.w600),
                              ),
                            if (!t.done && t.priority == Priority.high)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.flag_outlined, size: 13, color: k.late),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Penting',
                                    style: meta.copyWith(color: k.late, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 13),
              child: t.dueMinutes != null
                  ? Text(
                      formatJam(t.dueMinutes!),
                      style: meta.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
                    )
                  : t.repeat.repeats
                  ? Icon(Icons.repeat_rounded, size: 15, color: k.muted, semanticLabel: t.repeat.describe())
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Mood & kutipan
// ======================================================================

/// Lima wajah di kartu berwarna tegas; pilihan ditandai lingkaran terang yang meluncur.
class MoodCard extends StatelessWidget {
  const MoodCard({super.key, required this.store, required this.day});
  final BeresStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final mood = store.moodOn(day);
    final isToday = day == store.today;
    final soft = k.onStrong.withValues(alpha: .8);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.radius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isToday ? copy.moodPrompt : 'Mood ${hariNama[day.weekday - 1]}, ${day.day} ${bulanNama[day.month - 1]}',
            style: k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 26 : 21, height: 1.1, color: k.onStrong),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              final slot = box.maxWidth / 5;
              const d = 48.0;
              return SizedBox(
                height: d,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedPositioned(
                      duration: context.motion(Motion.slide),
                      curve: Motion.spring,
                      left: slot * ((mood ?? 3) - 1) + (slot - d) / 2,
                      top: 0,
                      width: d,
                      height: d,
                      child: AnimatedOpacity(
                        opacity: mood == null ? 0 : 1,
                        duration: context.motion(Motion.fast),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: k.onStrong,
                            shape: k.pill ? BoxShape.circle : BoxShape.rectangle,
                            borderRadius: k.pill ? null : BorderRadius.circular(k.radius),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: mood == i,
                              label: copy.moods[i - 1],
                              excludeSemantics: true,
                              child: InkResponse(
                                radius: 28,
                                onTap: () => store.setMood(day, i),
                                child: Center(
                                  child: TweenAnimationBuilder<Color?>(
                                    tween: ColorTween(end: mood == i ? k.strong : soft),
                                    duration: context.motion(Motion.fast),
                                    builder: (_, c, _) => Icon(moodIcons[i - 1], size: 30, color: c),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Center(
            child: AnimatedSwitcher(
              duration: context.motion(Motion.fast),
              child: Text(
                mood == null ? 'Ketuk wajah yang paling pas' : copy.moods[mood - 1],
                key: ValueKey(mood),
                style: TextStyle(color: k.onStrong, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kutipan harian dengan gaya bahasa pilihan user.
class QuoteCard extends StatelessWidget {
  const QuoteCard({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 18, 18),
      decoration: BoxDecoration(
        color: Color.alphaBlend(k.tertiary.withValues(alpha: k.isDark ? .14 : .38), k.bg),
        borderRadius: BorderRadius.circular(k.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.format_quote_rounded, size: 30, color: k.isDark ? k.tertiary : k.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                text,
                style: k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 22 : 18, height: 1.3, color: k.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pemilih mood ringkas (lima wajah dalam satu baris) untuk Kalender.
class MoodRow extends StatelessWidget {
  const MoodRow({super.key, required this.store, required this.day});
  final BeresStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final mood = store.moodOn(day);
    return LayoutBuilder(
      builder: (context, box) {
        final slot = box.maxWidth / 5;
        const d = 44.0;
        return SizedBox(
          height: d,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedPositioned(
                duration: context.motion(Motion.slide),
                curve: Motion.spring,
                left: slot * ((mood ?? 3) - 1) + (slot - d) / 2,
                top: 0,
                width: d,
                height: d,
                child: AnimatedOpacity(
                  opacity: mood == null ? 0 : 1,
                  duration: context.motion(Motion.fast),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: k.strong, shape: BoxShape.circle),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: mood == i,
                        label: 'Mood ${copy.moods[i - 1]}',
                        excludeSemantics: true,
                        child: InkResponse(
                          radius: 24,
                          onTap: () => store.setMood(day, i),
                          child: Center(
                            child: TweenAnimationBuilder<Color?>(
                              tween: ColorTween(end: mood == i ? k.onStrong : k.muted),
                              duration: context.motion(Motion.fast),
                              builder: (_, c, _) => Icon(moodIcons[i - 1], size: 26, color: c),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Kartu Saya: mood tujuh hari terakhir dan kaitannya dengan tugas yang beres.
class MoodWeekCard extends StatelessWidget {
  const MoodWeekCard({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final week = store.last7;
    final logged = [for (final d in week) store.moodOn(d)].whereType<int>().toList();
    // Bandingkan hari ber-mood baik (4–5) dengan hari berat (1–2) selama 30 hari terakhir.
    final month = [for (var i = 0; i < 30; i++) DateTime(store.today.year, store.today.month, store.today.day - i)];
    double avgDone(bool Function(int) f) {
      final days = month.where((d) => store.moodOn(d) != null && f(store.moodOn(d)!)).toList();
      return days.length < 2 ? -1 : days.fold(0, (a, d) => a + store.doneOn(d)) / days.length;
    }

    // Pembanding: hari ber-mood baik vs hari lain yang mood-nya juga dicatat.
    final good = avgDone((m) => m >= 4), other = avgDone((m) => m < 4);
    String fmt(double v) => v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',');
    final insight = good >= 0 && other >= 0 && good + other > 0
        ? 'Di hari mood-mu baik, rata-rata ${fmt(good)} tugas beres. Di hari lain, ${fmt(other)}.'
        : 'Catat mood beberapa hari lagi untuk melihat kaitannya dengan tugasmu.';
    return BeresCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Mood 7 hari', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              Text('${logged.length} dari 7 hari tercatat', style: TextStyle(color: k.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final d in week)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final m = store.moodOn(d);
                      return Semantics(
                        label: '${hariNama[d.weekday - 1]}: ${m == null ? 'belum dicatat' : copy.moods[m - 1]}',
                        excludeSemantics: true,
                        child: Column(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: m == null ? Colors.transparent : k.tertiary.withValues(alpha: k.isDark ? .22 : .6),
                                shape: BoxShape.circle,
                                border: m == null ? Border.all(color: k.line, width: 1.5) : null,
                              ),
                              child: m == null ? null : Icon(moodIcons[m - 1], size: 22, color: _textStrong(k)),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _hariPendek[d.weekday - 1],
                              style: TextStyle(
                                fontSize: 11,
                                color: d == store.today ? k.ink : k.muted,
                                fontWeight: d == store.today ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(insight, style: TextStyle(color: k.muted, fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }
}
