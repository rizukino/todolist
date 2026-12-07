import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/quick_parse.dart';
import '../domain/recurrence.dart';
import '../domain/weather.dart';
import '../domain/task.dart';
import '../domain/wellness.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'celebration.dart';
import 'home_screen.dart';
import 'streak_ui.dart';
import 'swipe.dart';
import 'task_detail_screen.dart';
import 'weather_ui.dart';
import 'wellness_ui.dart';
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
  const TodayView({super.key, required this.store, required this.onMe, required this.onFocus, this.focusLabel});
  final BeresStore store;

  /// Buka tab Saya (dari chip rentetan).
  final VoidCallback onMe;

  /// Buka layar Fokus (dari tombol di kartu pemandangan).
  final VoidCallback onFocus;

  /// Sisa waktu saat timer fokus sedang berjalan atau dijeda; null kalau tidak.
  final ValueListenable<String?>? focusLabel;

  /// Buka lembar tulis tugas (sama dengan tombol + di tengah bawah).

  @override
  Widget build(BuildContext context) {
    // Hari ini selalu hari ini; hari lain dilihat di Kalender.
    final d = store.today;
    final tasks = store.todayTasks;
    final k = BeresTokens.of(context);
    // Ikon status bar mengikuti langit pemandangan (gelap di atas langit terang, terang di Midnight).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: k.isDark || (store.sceneSky?.night ?? false) ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: _CoverScroll(
        hero: _TodayHero(store: store, tasks: tasks, onMe: onMe, onFocus: onFocus, focusLabel: focusLabel),
        sheetColor: k.bg,
        sheetRadius: max(20.0, k.radius + 6),
        children: [
          ScenePlanCard(store: store, day: d, tasks: tasks, onFocus: onFocus, focusLabel: focusLabel),
          // Sore hari atau setelah ada yang beres: mood naik ke atas supaya tidak terlewat.
          if (store.moodDue) ...[const SizedBox(height: 12), MoodLine(store: store, day: d)],
          _Appear(
            child: store.heavyDayOffer.isNotEmpty
                ? Padding(
                    key: const ValueKey('berat'),
                    padding: const EdgeInsets.only(top: 12),
                    child: HeavyDayCard(store: store, tasks: store.heavyDayOffer),
                  )
                : null,
          ),
          // Kosong: tidak ada ajakan di sini; tombol + di bawah sudah jadi tempat menulis.
          if (tasks.isNotEmpty) ...[const SizedBox(height: 22), TaskTimeline(store: store, tasks: tasks)],
          if (!store.moodDue) ...[const SizedBox(height: 22), MoodLine(store: store, day: d)],
          _Appear(
            child: switch (store.nudgeNow()) {
              final n? => Padding(
                key: ValueKey(n),
                padding: const EdgeInsets.only(top: 12),
                child: NudgeCard(store: store, nudge: n),
              ),
              null => null,
            },
          ),
          const SizedBox(height: 12),
          BodyCard(store: store, day: d),
        ],
      ),
    );
  }
}

/// Pemandangan di sepertiga atas layar (sampai ke bawah status bar), dengan tanggal, sapaan, kata hari ini
/// dan Mulai fokus di atasnya. Isi layar bergulir naik seperti lembaran yang menutupinya; pemandangannya
/// bergerak lebih lambat (sedikit paralaks) dan muncul lagi saat digulir ke atas.
class _CoverScroll extends StatefulWidget {
  const _CoverScroll({required this.hero, required this.children, required this.sheetColor, required this.sheetRadius});
  final Widget hero;
  final List<Widget> children;
  final Color sheetColor;
  final double sheetRadius;

  @override
  State<_CoverScroll> createState() => _CoverScrollState();
}

class _CoverScrollState extends State<_CoverScroll> {
  final _c = ScrollController();

  /// Tinggi pemandangan yang terukur (bisa lebih dari sepertiga layar kalau huruf diperbesar).
  double? _heroH;

  /// Lembaran naik sedikit menutupi ujung bawah pemandangan.
  static const overlap = 22.0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get _offset => _c.hasClients ? max(0, _c.offset) : 0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final top = mq.padding.top;
    final heroMin = max(mq.size.height / 3, 250.0) + top + overlap;
    final heroH = max(_heroH ?? heroMin, heroMin);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final raw = _c.hasClients ? _c.offset : 0.0;
    return Stack(
      children: [
        CustomScrollView(
          controller: _c,
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: heroH - overlap)),
            SliverToBoxAdapter(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.sheetColor,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(widget.sheetRadius)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children),
                ),
              ),
            ),
            // Sisa ruang supaya lembaran tetap rapat walau isinya pendek.
            SliverFillRemaining(hasScrollBody: false, child: ColoredBox(color: widget.sheetColor)),
          ],
        ),
        // Pemandangan di atas, tapi terpotong tepat di tepi lembaran: lembaran terlihat menutupinya.
        // Gambarnya tidak menangkap sentuhan, jadi geser di area kosong tetap menggulir; tombol dan nama tetap bisa diketuk.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final o = _c.hasClients ? _c.offset : raw;
              return ClipPath(
                clipper: _AboveSheet(sheetTop: heroH - overlap - o, radius: widget.sheetRadius),
                child: Transform.translate(offset: Offset(0, -max(0.0, o) * (reduce ? 1 : .5)), child: child),
              );
            },
            child: _MeasureHeight(
              onHeight: (h) {
                if (h != _heroH) setState(() => _heroH = h);
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: heroMin),
                child: MediaQuery(
                  data: mq.copyWith(padding: mq.padding.copyWith(bottom: overlap)),
                  child: widget.hero,
                ),
              ),
            ),
          ),
        ),
        // Status bar: begitu lembaran sampai di atas, beri latar supaya isinya tidak bertabrakan dengan jam dan sinyal.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final covered = (_offset - (heroH - overlap - top - 24)) / 24;
                return ColoredBox(color: widget.sheetColor.withValues(alpha: covered.clamp(0.0, 1.0)));
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Area di atas tepi lembaran, termasuk sudut di luar lengkung atasnya.
class _AboveSheet extends CustomClipper<Path> {
  const _AboveSheet({required this.sheetTop, required this.radius});
  final double sheetTop, radius;

  @override
  Path getClip(Size size) {
    final above = Path()..addRect(Rect.fromLTRB(0, 0, size.width, max(0, sheetTop + radius)));
    final sheet = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(0, sheetTop, size.width, sheetTop + radius * 3),
          topLeft: Radius.circular(radius),
          topRight: Radius.circular(radius),
        ),
      );
    return Path.combine(PathOperation.difference, above, sheet);
  }

  @override
  bool shouldReclip(_AboveSheet old) => old.sheetTop != sheetTop || old.radius != radius;
}

/// Melaporkan tinggi anaknya setelah tata letak (untuk jarak di atas lembaran).
class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasureHeight renderObject) => renderObject.onHeight = onHeight;
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);
  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h == _last) return;
    _last = h;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
  }
}

/// Isi pemandangan: tanggal, sapaan (ketuk untuk ganti nama), kata hari ini, dan Mulai fokus.
class _TodayHero extends StatelessWidget {
  const _TodayHero({required this.store, required this.tasks, required this.onMe, required this.onFocus, this.focusLabel});
  final BeresStore store;
  final List<Task> tasks;
  final VoidCallback onMe, onFocus;
  final ValueListenable<String?>? focusLabel;

  @override
  Widget build(BuildContext context) {
    final base = BeresTokens.of(context);
    final mq = MediaQuery.of(context);
    final total = tasks.length, done = tasks.where((t) => t.done).length;
    final day = store.today;
    // Malam di tema terang: teks di atas pemandangan jadi terang supaya tetap terbaca di langit gelap.
    final night = (store.sceneSky?.night ?? false) && !base.isDark;
    final k = night
        ? base.copyWith(ink: const Color(0xFFFBF4F0), muted: base.id == BeresThemeId.mekar ? const Color(0xFFEBD3DD) : const Color(0xFFD5E0D6))
        : base;
    final hero = Stack(
      // passthrough: tinggi minimum (sepertiga layar) sampai ke kolom, jadi sapaan di atas dan tombol di bawah.
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: LivingScene(progress: total == 0 ? 0 : done / total, mood: store.moodOn(day), sky: store.sceneSky, done: done),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, mq.padding.top + 14, 16, mq.padding.bottom + 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Header(store: store, onMe: onMe, onScene: night),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  _WeatherLine(store: store),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<String?>(
                    valueListenable: focusLabel ?? const _NoLabel(),
                    builder: (context, left, _) => FilledButton.icon(
                      onPressed: onFocus,
                      iconAlignment: IconAlignment.end,
                      icon: Icon(left == null ? Icons.arrow_forward_rounded : Icons.timer_rounded, size: 18),
                      label: Text(left == null ? 'Mulai fokus' : 'Lanjut fokus · $left', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                      style: FilledButton.styleFrom(
                        backgroundColor: k.strong,
                        foregroundColor: k.onStrong,
                        minimumSize: const Size(44, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
    return night
        ? Theme(
            data: Theme.of(context).copyWith(extensions: [k]),
            child: hero,
          )
        : hero;
  }
}

/// Kartu yang muncul atau hilang: tumbuh dan memudar, langsung kalau gerakan dikurangi.
class _Appear extends StatelessWidget {
  const _Appear({this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.motion(Motion.slide),
    switchInCurve: Motion.emphasized,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (c, a) => SizeTransition(
      sizeFactor: a,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: a, child: c),
    ),
    child: child ?? const SizedBox(key: ValueKey('kosong'), width: double.infinity),
  );
}

/// Satu baris cuaca di pemandangan ("Hujan di Bandung, 24°"). Belum diatur: ajakan kecil untuk menyalakannya.
class _WeatherLine extends StatelessWidget {
  const _WeatherLine({required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final w = store.weather;
    final fresh = w != null && w.freshAt(store.now);
    final icon = !fresh
        ? Icons.wb_cloudy_outlined
        : switch (w.sky) {
            Sky.cerah => w.isDay ? Icons.wb_sunny_rounded : Icons.bedtime_rounded,
            Sky.berawan => Icons.cloud_rounded,
            Sky.kabut => Icons.cloud_rounded,
            Sky.gerimis => Icons.grain_rounded,
            Sky.hujan => Icons.water_drop_rounded,
            Sky.badai => Icons.bolt_rounded,
          };
    final text = fresh ? w.line : (store.weatherSource == null ? 'Tampilkan cuaca di sini' : 'Cuaca belum terbaca');
    return Semantics(
      button: true,
      hint: 'Atur cuaca',
      child: InkWell(
        onTap: () => showWeatherSetup(context, store),
        borderRadius: BorderRadius.circular(k.controlRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: k.ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    color: fresh ? k.ink : k.muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _Header extends StatelessWidget {
  const _Header({required this.store, required this.onMe, this.onScene = false});
  final BeresStore store;
  final VoidCallback onMe;

  /// Di atas langit malam: tombol teks memakai tinta terang, bukan warna strong.
  final bool onScene;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final name = store.userName.trim();
    final streak = store.streak;
    final today = store.today;
    // Tanpa avatar di kanan atas: Saya sudah ada di tab bawah.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IgnorePointer(
          child: Text(
            '${hariNama[today.weekday - 1]}, ${today.day} ${bulanNama[today.month - 1]}',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: k.muted),
          ),
        ),
        const SizedBox(height: 4),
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
              foregroundColor: onScene ? k.ink : _textStrong(k),
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 40),
              alignment: Alignment.centerLeft,
            ),
            child: const Text('+ Isi namamu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        if (streak.count > 0) ...[SizedBox(height: name.isEmpty ? 2 : 10), StreakChip(streak: streak, onTap: onMe)],
      ],
    );
  }
}

// ======================================================================
// Pemandangan + rencana
// ======================================================================

/// Ringkasan rencana dengan bar dan persen. Pemandangannya (matahari naik seiring tugas beres)
/// sekarang di bagian atas layar Hari ini, di belakang sapaan.
class ScenePlanCard extends StatelessWidget {
  const ScenePlanCard({super.key, required this.store, required this.day, required this.tasks, required this.onFocus, this.focusLabel});
  final BeresStore store;
  final DateTime day;
  final List<Task> tasks;
  final VoidCallback onFocus;

  /// Sisa waktu sesi fokus yang sedang berjalan; tombolnya jadi "Lanjut fokus" plus sisa waktu.
  final ValueListenable<String?>? focusLabel;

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
                          if (tasks.any((t) => !t.done)) ...[
                            const SizedBox(height: 6),
                            LoadTag(level: isToday ? store.todayLevel : loadLevel(dayLoad(tasks, day))),
                          ],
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
  LandscapePainter(this.k, {required this.progress, this.mood, this.sky, this.grown = 0, this.t = .3});
  final BeresTokens k;
  final double progress;

  /// Mood hari itu (1 berat sampai 5 baik) menentukan cuaca kalau tidak ada cuaca asli; null = langit biasa.
  final int? mood;

  /// Cuaca asli di lokasi user (menggantikan mood untuk langit), termasuk malam, badai, kabut, dan musim.
  final SceneSky? sky;

  /// Jumlah tugas beres (boleh pecahan saat sedang tumbuh): tiap satu menambah pohon, rumah menyala, atau semak teh.
  final double grown;

  /// Fase putaran 0..1 untuk awan, hujan, dan burung.
  final double t;

  static const maxGrown = 10;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.clipRect(Offset.zero & s);
    final horizon = h * .62;
    var (skyTop, skyLow, ridges, sunColor) = switch (k.id) {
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
    final mood = sky?.level ?? this.mood;
    // Malam di tema terang: langit ungu/hijau tua dan bulan sabit. Midnight sudah selalu malam.
    final night = (sky?.night ?? false) && k.id != BeresThemeId.tangguh;
    if (night) {
      final (top, low, hill) = k.id == BeresThemeId.mekar
          ? (const Color(0xFF2E1F3A), const Color(0xFF6B3F5E), const Color(0xFF2A1B2E))
          : (const Color(0xFF18232A), const Color(0xFF3A4A45), const Color(0xFF142019));
      skyTop = Color.lerp(skyTop, top, .88)!;
      skyLow = Color.lerp(skyLow, low, .8)!;
      ridges = [for (final (i, r) in ridges.indexed) Color.lerp(r, hill, .45 + i * .08)!];
      sunColor = const Color(0xFFF4EEE2);
    }
    // Kemarau: bukit sedikit lebih kering dan hangat. Musim hujan: kabut di kaki bukit lebih tebal.
    final dry = sky?.dry ?? false;
    if (dry) {
      ridges = [for (final r in ridges) Color.lerp(r, const Color(0xFFD8B47C), k.isDark ? .05 : .13)!];
    }
    final mistAlpha = sky == null ? .45 : (dry ? .28 : .58);
    // Hari yang berat: langit lebih kelabu.
    final gloom = switch (mood) {
      1 => .38,
      2 => .22,
      _ => 0.0,
    };
    if (gloom > 0) {
      final grey = k.isDark ? const Color(0xFF0A101C) : const Color(0xFFB7BDC9);
      skyTop = Color.lerp(skyTop, grey, gloom)!;
      skyLow = Color.lerp(skyLow, grey, gloom)!;
    }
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
    if (k.id == BeresThemeId.tangguh || night) {
      final star = Paint()..color = const Color(0xFFEAF0F8);
      for (var i = 0; i < (night ? 18 : 26); i++) {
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
    if (k.id == BeresThemeId.tangguh || night) {
      // Bulan sabit: lingkaran langit menutup sebagian bulan.
      c.drawCircle(sun + Offset(sunR * .45, -sunR * .25), sunR * .9, Paint()..color = Color.lerp(skyTop, skyLow, (sun.dy / h).clamp(0, 1))!);
    }
    if (k.id == BeresThemeId.tangguh) {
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

    final dark = k.isDark || night;
    if (mood == 5 && !dark) _rays(c, sun, sunR, sunColor);
    if (mood != null && mood <= 3) _clouds(c, s, mood, night: night);
    if (mood == 4 && !dark) _birds(c, s);
    if ((mood == 5 || (mood == 4 && night)) && dark) _shootingStar(c, s);

    // Empat punggung bukit, makin dekat makin gelap dan makin rendah.
    for (var layer = 0; layer < 4; layer++) {
      // Yang tumbuh berdiri di punggung bukit ketiga, lalu bukit terdepan menutup kakinya.
      if (layer == 3) _grow(c, s);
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
              colors: [
                skyLow.withValues(alpha: 0),
                skyLow.withValues(alpha: mistAlpha),
                skyLow.withValues(alpha: 0),
              ],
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
    if (sky?.fog ?? false) _fog(c, s, skyLow);
    if (mood != null && mood <= 2) _rain(c, s, mood == 1 ? 64 : 30);
    if (sky?.storm ?? false) _lightning(c, s);
  }

  double _frac(double v) => v - v.floorToDouble();

  void _clouds(Canvas c, Size s, int mood, {bool night = false}) {
    final w = s.width, h = s.height;
    final n = switch (mood) {
      1 => 4,
      2 => 3,
      _ => 2,
    };
    final color = k.isDark
        ? const Color(0xFF2B3B5A)
        : night
        ? const Color(0xFF55485E)
        : mood <= 2
        ? const Color(0xFFE6E4EA)
        : Colors.white;
    final rnd = Random(11);
    for (var i = 0; i < n; i++) {
      final cw = w * (.22 + rnd.nextDouble() * .12);
      // Putaran bulat per siklus supaya awan tidak meloncat saat siklus berulang.
      final speed = 1.0 + rnd.nextInt(2);
      final x = _frac(rnd.nextDouble() + t * speed) * (w + cw * 2) - cw;
      final y = h * (.12 + rnd.nextDouble() * .26);
      final p = Paint()..color = color.withValues(alpha: k.isDark ? .92 : (mood <= 2 ? .95 : .85));
      final ch = cw * .32;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, cw, ch), Radius.circular(ch / 2)), p);
      c.drawCircle(Offset(x + cw * .34, y + ch * .1), ch * .62, p);
      c.drawCircle(Offset(x + cw * .62, y + ch * .02), ch * .8, p);
    }
  }

  /// Kabut: pita tipis yang bergeser pelan di depan bukit.
  void _fog(Canvas c, Size s, Color tone) {
    final w = s.width, h = s.height;
    for (var i = 0; i < 3; i++) {
      final y = h * (.5 + i * .12);
      final dx = (_frac(t * (1 + i) + i * .3) - .5) * w * .3;
      final r = Rect.fromLTWH(-w * .2 + dx, y, w * 1.4, h * .09);
      c.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(h * .05)),
        Paint()..shader = LinearGradient(colors: [tone.withValues(alpha: 0), tone.withValues(alpha: .55), tone.withValues(alpha: 0)]).createShader(r),
      );
    }
  }

  /// Badai: kilat sesekali (berhenti kalau gerakan dikurangi, karena t tetap).
  void _lightning(Canvas c, Size s) {
    final f = _frac(t * 9);
    if (f > .035) return;
    final a = 1 - f / .035;
    c.drawRect(Offset.zero & s, Paint()..color = Colors.white.withValues(alpha: .22 * a));
    final w = s.width, h = s.height;
    final x = w * (.25 + _frac(t * 3.7) * .3);
    c.drawPath(
      Path()
        ..moveTo(x, h * .08)
        ..lineTo(x - w * .03, h * .24)
        ..lineTo(x + w * .01, h * .25)
        ..lineTo(x - w * .025, h * .42),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFF6D8).withValues(alpha: a),
    );
  }

  void _rain(Canvas c, Size s, int n) {
    final w = s.width, h = s.height;
    final rnd = Random(5);
    final p = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = (k.isDark ? const Color(0xFF9FB4D6) : const Color(0xFF6F7F9C)).withValues(alpha: .42);
    for (var i = 0; i < n; i++) {
      final x0 = rnd.nextDouble() * (w + 30);
      final y = _frac(rnd.nextDouble() + t * (36 + rnd.nextInt(10))) * (h + 20) - 10;
      final len = 7 + rnd.nextDouble() * 6;
      final x = x0 - y * .18;
      c.drawLine(Offset(x, y), Offset(x - len * .18, y + len), p);
    }
  }

  void _rays(Canvas c, Offset sun, double r, Color color) {
    final p = Paint()..color = color.withValues(alpha: k.isDark ? .06 : .16);
    const n = 10;
    final spin = t * pi * 2 / n;
    for (var i = 0; i < n; i++) {
      final a = spin + i * pi * 2 / n;
      c.drawPath(
        Path()
          ..moveTo(sun.dx, sun.dy)
          ..lineTo(sun.dx + cos(a - .09) * r * 3.6, sun.dy + sin(a - .09) * r * 3.6)
          ..lineTo(sun.dx + cos(a + .09) * r * 3.6, sun.dy + sin(a + .09) * r * 3.6)
          ..close(),
        p,
      );
    }
  }

  void _birds(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = ridges3(k).withValues(alpha: .7);
    for (final (i, b) in const [(.5, .2), (.56, .27), (.62, .17)].indexed) {
      final x = w * _frac(b.$1 + t), y = h * b.$2;
      final flap = sin((t * 100 + i) * pi) * 2.4;
      c.drawPath(
        Path()
          ..moveTo(x - 5, y - flap)
          ..quadraticBezierTo(x - 2, y - 2, x, y)
          ..quadraticBezierTo(x + 2, y - 2, x + 5, y - flap),
        p,
      );
    }
  }

  void _shootingStar(Canvas c, Size s) {
    final p = _frac(t * 3);
    if (p > .18) return;
    final q = p / .18;
    final from = Offset(s.width * (.15 + q * .4), s.height * (.08 + q * .18));
    c.drawLine(
      from,
      from - const Offset(26, 11),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFEAF0F8).withValues(alpha: 1 - q),
            const Color(0x00EAF0F8),
          ],
        ).createShader(Rect.fromPoints(from, from - const Offset(26, 11))),
    );
  }

  static Color ridges3(BeresTokens k) => switch (k.id) {
    BeresThemeId.mekar => const Color(0xFFB85B7C),
    BeresThemeId.tangguh => const Color(0xFF0C1526),
    BeresThemeId.kalem => const Color(0xFF2E5139),
  };

  /// Satu elemen per tugas beres, berjajar di kanan supaya tidak tertutup tombol.
  void _grow(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final n = min(grown, maxGrown.toDouble());
    if (n <= 0) return;
    final u = h * .085;
    // Barisan belakang dulu (ganjil), lalu depan (genap), supaya yang depan menutupi.
    final order = [for (var i = 1; i < maxGrown; i += 2) i, for (var i = 0; i < maxGrown; i += 2) i];
    for (final i in order) {
      final g = (n - i).clamp(0.0, 1.0);
      if (g <= 0) continue;
      final scale = Curves.easeOutBack.transform(g);
      final back = i.isOdd;
      final x = w * (.52 + .046 * i);
      final y = h * (back ? .775 : .805);
      c
        ..save()
        ..translate(x, y)
        ..scale(scale * (back ? .82 : 1));
      switch (k.id) {
        case BeresThemeId.mekar:
          _blossomTree(c, u, i);
        case BeresThemeId.tangguh:
          _cabin(c, u, i);
        case BeresThemeId.kalem:
          _teaBush(c, u, i);
      }
      c.restore();
    }
  }

  void _blossomTree(Canvas c, double u, int i) {
    c.drawLine(
      Offset.zero,
      Offset(0, -u * 1.15),
      Paint()
        ..strokeWidth = u * .2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8A4B5C),
    );
    final deep = Paint()..color = i % 3 == 0 ? const Color(0xFFE5809E) : const Color(0xFFEE97B0);
    final light = Paint()..color = const Color(0xFFFAC6D4);
    c
      ..drawCircle(Offset(-u * .42, -u * 1.25), u * .5, deep)
      ..drawCircle(Offset(u * .42, -u * 1.3), u * .48, deep)
      ..drawCircle(Offset(0, -u * 1.62), u * .6, deep)
      ..drawCircle(Offset(-u * .15, -u * 1.72), u * .3, light)
      ..drawCircle(Offset(u * .3, -u * 1.38), u * .2, light);
  }

  void _cabin(Canvas c, double u, int i) {
    final glow = k.accent;
    final wW = u * 1.15, hH = u * .8;
    c.drawCircle(
      Offset(0, -hH * .55),
      u * 1.5,
      Paint()
        ..shader = RadialGradient(colors: [glow.withValues(alpha: .35), glow.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: Offset(0, -hH * .55), radius: u * 1.5)),
    );
    final body = Paint()..color = const Color(0xFF070E1A);
    c.drawRect(Rect.fromLTWH(-wW / 2, -hH, wW, hH), body);
    c.drawPath(
      Path()
        ..moveTo(-wW * .62, -hH)
        ..lineTo(0, -hH - u * .62)
        ..lineTo(wW * .62, -hH)
        ..close(),
      body,
    );
    final win = Paint()..color = i.isEven ? const Color(0xFFFFC15E) : glow;
    c.drawRect(Rect.fromCenter(center: Offset(-wW * .2, -hH * .55), width: u * .3, height: u * .3), win);
    if (i % 3 != 1) c.drawRect(Rect.fromCenter(center: Offset(wW * .22, -hH * .55), width: u * .26, height: u * .3), win);
  }

  void _teaBush(Canvas c, double u, int i) {
    // Pagar teh yang dipangkas membulat, dengan garis petikan yang lebih muda.
    final dome = Path()
      ..moveTo(-u * 1.05, 0)
      ..cubicTo(-u * 1.05, -u * 1.15, u * 1.05, -u * 1.15, u * 1.05, 0)
      ..close();
    c.drawPath(dome, Paint()..color = const Color(0xFF365E43));
    final stripe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .16
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6F9A6F);
    c
      ..save()
      ..clipPath(dome);
    for (final y in [.28, .58]) {
      c.drawPath(
        Path()
          ..moveTo(-u * 1.1, -u * y + u * .12)
          ..quadraticBezierTo(0, -u * y - u * .14, u * 1.1, -u * y + u * .12),
        stripe,
      );
    }
    c.restore();
    c.drawPath(
      Path()
        ..moveTo(-u * .55, -u * .74)
        ..quadraticBezierTo(0, -u * .92, u * .5, -u * .76),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .14
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFA9C79F),
    );
    if (i % 4 == 2) {
      // Sesekali ada bunga teh putih.
      c.drawCircle(Offset(u * .5, -u * .55), u * .16, Paint()..color = const Color(0xFFF8F3EA));
    }
  }

  @override
  bool shouldRepaint(LandscapePainter o) => o.progress != progress || o.k != k || o.mood != mood || o.sky != sky || o.grown != grown || o.t != t;
}

/// Pemandangan yang hidup: cuaca bergerak pelan dan elemen tumbuh setiap ada tugas yang beres.
/// Gerakan berhenti saat pengguna meminta animasi dikurangi.
class LivingScene extends StatefulWidget {
  const LivingScene({super.key, required this.progress, required this.mood, required this.done, this.sky});
  final double progress;
  final int? mood;
  final int done;

  /// Cuaca asli; kalau ada, langit mengikuti ini, bukan mood.
  final SceneSky? sky;

  @override
  State<LivingScene> createState() => _LivingSceneState();
}

class _LivingSceneState extends State<LivingScene> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  void _sync() {
    final still = MediaQuery.of(context).disableAnimations || (widget.mood == null && widget.sky?.level == null);
    if (still) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LivingScene old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  String _describe(BuildContext context) {
    final weather = switch (widget.sky?.level ?? widget.mood) {
      _ when widget.sky?.storm ?? false => 'badai petir',
      _ when widget.sky?.fog ?? false => 'berkabut',
      1 => 'hujan',
      2 => 'gerimis',
      3 => 'berawan',
      4 => 'cerah',
      5 => 'cerah berseri',
      _ => null,
    };
    final thing = switch (BeresTokens.of(context).id) {
      BeresThemeId.mekar => 'pohon sakura',
      BeresThemeId.tangguh => 'rumah menyala',
      BeresThemeId.kalem => 'semak teh',
    };
    final n = min(widget.done, LandscapePainter.maxGrown);
    return ['Pemandangan', if (widget.sky?.night ?? false) 'malam', ?weather, if (n > 0) '$n $thing'].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final slow = context.motion(const Duration(milliseconds: 1100));
    return Semantics(
      label: _describe(context),
      image: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: min(widget.done, LandscapePainter.maxGrown).toDouble()),
        duration: context.motion(const Duration(milliseconds: 900)),
        curve: Curves.linear,
        builder: (_, grown, _) => TweenAnimationBuilder<double>(
          tween: Tween(end: widget.progress),
          duration: slow,
          curve: Motion.emphasized,
          builder: (_, v, _) => AnimatedBuilder(
            animation: _loop,
            builder: (_, _) => CustomPaint(
              painter: LandscapePainter(k, progress: v, mood: widget.mood, sky: widget.sky, grown: grown, t: _loop.isAnimating ? _loop.value : .3),
            ),
          ),
        ),
      ),
    );
  }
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
    return SwipeToDone(
      done: t.done,
      onDelete: () {
        final messenger = ScaffoldMessenger.of(context);
        final removed = store.delete(t.id);
        if (removed == null) return;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              persist: false,

              content: Text('"${removed.title}" dihapus'),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(label: 'Urungkan', onPressed: () => store.restore(removed)),
            ),
          );
      },
      onCommit: (pos) {
        final wasDone = t.done;
        final allDone = store.toggleDone(t.id);
        if (!wasDone) celebrateDone(context, pos, allDone: allDone);
      },
      child: InkWell(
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
                          if (!wasDone) celebrateDone(context, pos, allDone: allDone);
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
      ),
    );
  }
}

// ======================================================================
// Mood & kutipan
// ======================================================================

/// Mood di Hari ini: kartu ringan dengan lima wajah; setelah dipilih menyusut jadi satu baris dengan tombol Ubah.
class MoodLine extends StatefulWidget {
  const MoodLine({super.key, required this.store, required this.day});
  final BeresStore store;
  final DateTime day;

  @override
  State<MoodLine> createState() => _MoodLineState();
}

class _MoodLineState extends State<MoodLine> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final mood = widget.store.moodOn(widget.day);
    final open = mood == null || _editing;
    return BeresCard(
      padding: EdgeInsets.fromLTRB(16, open ? 12 : 4, open ? 16 : 6, open ? 10 : 4),
      // AnimatedSwitcher, bukan AnimatedSize: durasi nol (kurangi gerakan) membuat AnimatedSize gagal di dalam sliver.
      child: AnimatedSwitcher(
        duration: context.motion(Motion.fast),
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
        child: open
            ? Column(
                key: const ValueKey('pilih'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(copy.moodPrompt, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 8),
                  _MoodPick(store: widget.store, day: widget.day, onPicked: () => setState(() => _editing = false)),
                ],
              )
            : Row(
                key: const ValueKey('ringkas'),
                children: [
                  Icon(moodIcons[mood - 1], color: k.primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Mood hari ini  ',
                            style: TextStyle(color: k.muted),
                          ),
                          TextSpan(
                            text: copy.moods[mood - 1],
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(onPressed: () => setState(() => _editing = true), child: const Text('Ubah')),
                ],
              ),
      ),
    );
  }
}

class _MoodPick extends StatelessWidget {
  const _MoodPick({required this.store, required this.day, required this.onPicked});
  final BeresStore store;
  final DateTime day;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) => Listener(
    // Setelah memilih, beri jeda sebentar supaya pilihannya terlihat sebelum menyusut.
    onPointerUp: (_) => Future.delayed(const Duration(milliseconds: 450), () {
      if (context.mounted && store.moodOn(day) != null) onPicked();
    }),
    child: MoodRow(store: store, day: day),
  );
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

/// Label kosong untuk kartu tanpa timer.
class _NoLabel implements ValueListenable<String?> {
  const _NoLabel();
  @override
  String? get value => null;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}
