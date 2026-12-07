import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../domain/wellness.dart';
import '../platform/image_saver.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'streak_ui.dart';
import 'tea.dart';
import 'today.dart';

const _hariPanjang = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _inisial = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

/// Angka-angka 7 hari terakhir untuk recap.
class RecapData {
  RecapData(BeresStore s)
    : days = s.last7,
      done = [for (final d in s.last7) s.doneOn(d)],
      moods = [for (final d in s.last7) s.moodOn(d)],
      cups = s.focus.where((f) => !dateOnly(f.end).isBefore(s.last7.first)).length,
      focusMinutes = s.last7.fold(0, (a, d) => a + s.focusMinutesOn(d)),
      streak = s.streak.count,
      body = [for (final d in s.last7) s.body[d]],
      name = s.userName.trim().split(RegExp(r'\s+')).first;

  final List<DateTime> days;
  final List<int> done;
  final List<int?> moods;
  final int cups, focusMinutes, streak;
  final String name;

  /// Catatan badan tiap hari (null kalau kosong).
  final List<BodyDay?> body;

  Iterable<BodyDay> get _logged => body.whereType<BodyDay>();
  double? get avgWater => _avg([
    for (final b in _logged)
      if (b.water > 0) b.water,
  ]);
  double? get avgSleep => _avg([for (final b in _logged) ?b.sleep]);
  int get regularMeals => _logged.where((b) => b.mealCount == 3).length;
  bool get hasBody => _logged.isNotEmpty;
  static double? _avg(List<int> x) => x.isEmpty ? null : x.reduce((a, b) => a + b) / x.length;

  int get totalDone => done.fold(0, (a, b) => a + b);
  int get bestIndex => done.indexOf(done.reduce(max));

  /// Mood yang paling sering; kalau seri, yang lebih baik.
  int? get topMood {
    final logged = moods.whereType<int>();
    if (logged.isEmpty) return null;
    final c = <int, int>{};
    for (final m in logged) {
      c[m] = (c[m] ?? 0) + 1;
    }
    return c.entries.reduce((a, b) => b.value > a.value || (b.value == a.value && b.key > a.key) ? b : a).key;
  }

  String get range {
    final a = days.first, b = days.last;
    return a.month == b.month
        ? '${a.day} sampai ${b.day} ${bulanNama[b.month - 1]}'
        : '${a.day} ${bulanNama[a.month - 1]} sampai ${b.day} ${bulanNama[b.month - 1]}';
  }
}

String _closing(BeresThemeId voice, RecapData d) {
  // Minggu yang kosong tidak dipuji, cukup ditemani.
  final quiet = d.totalDone == 0 && d.cups == 0;
  return switch (voice) {
    BeresThemeId.mekar => quiet ? 'Minggu yang tenang. Minggu depan, satu langkah kecil.' : 'Kamu udah jalan sejauh ini. Bangga, deh!',
    BeresThemeId.tangguh => quiet ? 'Minggu ini sepi misi. Mulai lagi Senin.' : 'Minggu tuntas. Siap misi berikutnya.',
    BeresThemeId.kalem => quiet ? 'Minggu yang pelan. Tidak apa-apa.' : 'Satu minggu lagi, dijalani pelan-pelan.',
  };
}

/// Buka recap 7 hari ala story.
Future<void> openRecap(BuildContext context, BeresStore store) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    fullscreenDialog: true,
    transitionDuration: context.motion(const Duration(milliseconds: 420)),
    reverseTransitionDuration: context.motion(const Duration(milliseconds: 260)),
    pageBuilder: (_, _, _) => RecapScreen(store: store),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(begin: .94, end: 1.0).animate(CurvedAnimation(parent: a, curve: Motion.emphasized)),
        child: child,
      ),
    ),
  ),
);

class RecapScreen extends StatefulWidget {
  const RecapScreen({super.key, required this.store});
  final BeresStore store;

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen> with SingleTickerProviderStateMixin {
  static const _pages = 6;
  static const _perPage = Duration(seconds: 6);
  late final _clock = AnimationController(vsync: this, duration: _perPage)..addStatusListener(_onTick);
  late final RecapData _d = RecapData(widget.store);
  final _shareKey = GlobalKey();
  int _i = 0;
  bool _saving = false;

  bool get _auto => !MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  void _onTick(AnimationStatus s) {
    if (s == AnimationStatus.completed && _i < _pages - 1) _go(_i + 1);
  }

  void _restart() {
    _clock.stop();
    _clock.value = 0;
    if (_auto && _i < _pages - 1) _clock.forward();
  }

  void _go(int i) {
    if (i < 0 || i >= _pages) return;
    setState(() => _i = i);
    _restart();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final box = _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (box == null) return;
      final image = await box.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null) return;
      final d = _d.days.last;
      final r = await saveImage(png.buffer.asUint8List(), 'beres-recap-${d.year}-${d.month}-${d.day}');
      messenger.showSnackBar(
        SnackBar(
          persist: false,

          content: Text(r.message),
          action: r.share == null ? null : SnackBarAction(label: 'Bagikan', onPressed: () => r.share!()),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final (bg, fg) = switch (_i) {
      1 || 5 => (k.strong, k.onStrong),
      _ => (k.bg, k.ink),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ThemeData.estimateBrightnessForColor(bg) == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        body: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(_i + 1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(_i - 1),
            const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
          },
          child: Focus(
            autofocus: true,
            child: AnimatedContainer(
              duration: context.motion(const Duration(milliseconds: 400)),
              color: bg,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 4, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: AnimatedBuilder(
                              animation: _clock,
                              builder: (_, _) => Row(
                                children: [
                                  for (var p = 0; p < _pages; p++)
                                    Expanded(
                                      child: Container(
                                        height: 4,
                                        margin: const EdgeInsets.symmetric(horizontal: 2),
                                        decoration: BoxDecoration(color: fg.withValues(alpha: .25), borderRadius: BorderRadius.circular(2)),
                                        alignment: Alignment.centerLeft,
                                        child: FractionallySizedBox(
                                          widthFactor: p < _i
                                              ? 1
                                              : p == _i
                                              ? (_auto && _i < _pages - 1 ? _clock.value : 1)
                                              : 0,
                                          child: Container(
                                            decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(2)),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup recap',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: Icon(Icons.close_rounded, color: fg),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (e) {
                          final w = context.size?.width ?? 1;
                          _go(e.localPosition.dx < w * .3 ? _i - 1 : _i + 1);
                        },
                        onLongPressStart: (_) => _clock.stop(),
                        onLongPressEnd: (_) {
                          if (_auto && _i < _pages - 1) _clock.forward();
                        },
                        child: AnimatedSwitcher(
                          duration: context.motion(const Duration(milliseconds: 380)),
                          switchInCurve: Motion.emphasized,
                          transitionBuilder: (c, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a),
                              child: c,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(_i),
                            child: switch (_i) {
                              0 => _Cover(d: _d),
                              1 => _Tasks(d: _d),
                              2 => _Moods(d: _d),
                              3 => _Focus(d: _d),
                              4 => _Body(d: _d),
                              _ => _Closing(d: _d, shareKey: _shareKey, saving: _saving, onSave: _save),
                            },
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Sebelumnya',
                            onPressed: _i == 0 ? null : () => _go(_i - 1),
                            icon: Icon(Icons.chevron_left_rounded, color: _i == 0 ? fg.withValues(alpha: .3) : fg),
                          ),
                          Expanded(
                            child: Text(
                              _i == 0 ? 'Ketuk kanan untuk lanjut' : '',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: fg.withValues(alpha: .8), fontSize: 12.5),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Berikutnya',
                            onPressed: _i == _pages - 1 ? null : () => _go(_i + 1),
                            icon: Icon(Icons.chevron_right_rounded, color: _i == _pages - 1 ? fg.withValues(alpha: .3) : fg),
                          ),
                        ],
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

/// Isi satu halaman: rata kiri, bisa digulir kalau huruf diperbesar.
class _Page extends StatelessWidget {
  const _Page({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: max(0, box.maxHeight - 24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: children),
      ),
    ),
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final total = d.totalDone;
    return _Page(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(k.radius),
          child: SizedBox(
            height: 230,
            width: double.infinity,
            child: LivingScene(progress: total == 0 ? .15 : .85, mood: d.topMood, done: total),
          ),
        ),
        const SizedBox(height: 26),
        Text(d.name.isEmpty ? 'Minggumu' : 'Minggu\n${d.name}', style: k.display.copyWith(fontSize: 52, height: 1.02, color: k.ink)),
        const SizedBox(height: 10),
        Text(
          d.range,
          style: TextStyle(color: k.muted, fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _Tasks extends StatelessWidget {
  const _Tasks({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final fg = k.onStrong;
    final top = max(1, d.done.reduce(max));
    final total = d.totalDone;
    return _Page(
      children: [
        Text(
          'Tugas yang beres',
          style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: total.toDouble()),
          duration: context.motion(const Duration(milliseconds: 1200)),
          curve: Motion.emphasized,
          builder: (_, v, _) => Text(
            '${v.round()}',
            style: k.display.copyWith(fontSize: 128, height: 1, color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 130,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, n) in d.done.indexed)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '$n',
                        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: n / top),
                        duration: context.motion(Duration(milliseconds: 600 + i * 90)),
                        curve: Motion.emphasized,
                        builder: (_, v, _) => Container(
                          height: max(4, 84 * v),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: fg.withValues(alpha: i == d.bestIndex && n > 0 ? 1 : .45),
                            borderRadius: BorderRadius.circular(k.id == BeresThemeId.tangguh ? 2 : 6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_inisial[d.days[i].weekday - 1], style: TextStyle(color: fg, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          total == 0
              ? 'Minggu ini masih kosong. Minggu depan, mulai dari satu tugas kecil.'
              : 'Paling ngebut: ${_hariPanjang[d.days[d.bestIndex].weekday - 1]}, ${d.done[d.bestIndex]} tugas.',
          style: TextStyle(color: fg, fontSize: 17, height: 1.4, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _Moods extends StatelessWidget {
  const _Moods({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final top = d.topMood;
    final ink = k.isDark ? k.primary : k.strong;
    return _Page(
      children: [
        Text('Cuaca hatimu', style: k.display.copyWith(fontSize: 44, height: 1.05, color: k.ink)),
        const SizedBox(height: 26),
        Row(
          children: [
            for (final (i, m) in d.moods.indexed)
              Expanded(
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: context.motion(Duration(milliseconds: 300 + i * 110)),
                      curve: Motion.spring,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: m == null
                          ? Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: k.line, shape: BoxShape.circle),
                              ),
                            )
                          : Icon(moodIcons[m - 1], size: 34, color: ink, semanticLabel: copy.moods[m - 1]),
                    ),
                    const SizedBox(height: 6),
                    Text(_inisial[d.days[i].weekday - 1], style: TextStyle(color: k.muted, fontSize: 12)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Text(
          top == null ? 'Belum ada mood yang dicatat minggu ini. Coba catat di Hari ini, cuma satu ketukan.' : 'Paling sering: ${copy.moods[top - 1]}.',
          style: TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w700, color: k.ink),
        ),
        if (top != null) ...[
          const SizedBox(height: 6),
          Text('${d.moods.whereType<int>().length} dari 7 hari tercatat.', style: TextStyle(color: k.muted, fontSize: 15)),
        ],
      ],
    );
  }
}

class _Focus extends StatelessWidget {
  const _Focus({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final m = d.focusMinutes;
    final time = m >= 60 ? '${m ~/ 60} jam${m % 60 == 0 ? '' : ' ${m % 60} menit'}' : '$m menit';
    return _Page(
      children: [
        Center(
          child: SizedBox(
            width: 220,
            height: 180,
            child: TeaCup(level: d.cups == 0 ? 0 : 1, running: d.cups > 0, spillCount: 0, spillFrom: 0),
          ),
        ),
        const SizedBox(height: 24),
        Text(d.cups == 0 ? 'Cangkirnya masih kosong' : '${d.cups} cangkir teh', style: k.display.copyWith(fontSize: 44, height: 1.05, color: k.ink)),
        const SizedBox(height: 10),
        Text(
          d.cups == 0
              ? 'Belum ada sesi Fokus minggu ini. Satu sesi 15 menit sudah cukup untuk mulai.'
              : 'Diseduh dari $time fokus. Setiap sesi yang selesai jadi satu cangkir.',
          style: TextStyle(fontSize: 17, height: 1.45, color: k.ink),
        ),
      ],
    );
  }
}

String _dec(double v) => v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',');

class _Body extends StatelessWidget {
  const _Body({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    Widget stat(String n, String label, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 26, color: k.isDark ? k.primary : k.strong),
          const SizedBox(width: 14),
          SizedBox(
            width: 78,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(n, style: k.display.copyWith(fontSize: 40, height: 1, color: k.ink)),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 16, height: 1.3, color: k.ink)),
          ),
        ],
      ),
    );
    return _Page(
      children: [
        Text('Badan seminggu', style: k.display.copyWith(fontSize: 44, height: 1.05, color: k.ink)),
        const SizedBox(height: 28),
        if (!d.hasBody)
          Text(
            'Belum ada catatan makan, air, atau tidur minggu ini. Satu ketukan di Hari ini sudah cukup untuk mulai.',
            style: TextStyle(fontSize: 17, height: 1.45, color: k.ink),
          )
        else ...[
          stat(d.avgWater == null ? '-' : _dec(d.avgWater!), 'gelas air sehari', Icons.water_drop_outlined),
          stat('${d.regularMeals}', 'hari makan tiga kali', Icons.restaurant_rounded),
          stat(d.avgSleep == null ? '-' : _dec(d.avgSleep!), 'jam tidur semalam, rata-rata', Icons.bedtime_outlined),
          const SizedBox(height: 4),
          Text('Dari hari yang kamu catat saja.', style: TextStyle(color: k.muted, fontSize: 14)),
        ],
      ],
    );
  }
}

class _Closing extends StatelessWidget {
  const _Closing({required this.d, required this.shareKey, required this.saving, required this.onSave});
  final RecapData d;
  final GlobalKey shareKey;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return _Page(
      children: [
        Text(_closing(k.voice, d), style: k.display.copyWith(fontSize: 32, height: 1.1, color: k.onStrong)),
        const SizedBox(height: 18),
        RepaintBoundary(
          key: shareKey,
          child: _ShareCard(d: d),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: saving ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: k.onStrong,
              foregroundColor: k.strong,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
            ),
            icon: const Icon(Icons.download_rounded, size: 20),
            label: Text(saving ? 'Menyimpan…' : 'Simpan gambar'),
          ),
        ),
      ],
    );
  }
}

/// Kartu yang disimpan jadi gambar: pemandangan, tiga angka, dan nama aplikasi.
class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.d});
  final RecapData d;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final ink = k.isDark ? k.primary : k.strong;
    Widget stat(String n, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            n,
            style: k.display.copyWith(fontSize: 34, height: 1, color: ink, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.25, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(color: k.bg, borderRadius: BorderRadius.circular(k.radius)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 120,
            child: CustomPaint(
              painter: LandscapePainter(
                k,
                progress: d.totalDone == 0 ? .15 : .85,
                mood: d.topMood,
                grown: min(d.totalDone, LandscapePainter.maxGrown).toDouble(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.name.isEmpty ? 'Minggu ini, ${d.range}' : 'Minggu ${d.name}, ${d.range}',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: k.ink),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [stat('${d.totalDone}', 'tugas beres'), stat('${d.cups}', 'cangkir fokus'), stat('${d.streak}', 'hari beruntun')],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(streakIcon(k.id), size: 16, color: ink),
                    const SizedBox(width: 6),
                    Text('Beres', style: k.display.copyWith(fontSize: 18, color: k.ink)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pita di Saya untuk membuka recap.
class RecapBanner extends StatelessWidget {
  const RecapBanner({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final d = RecapData(store);
    return Material(
      color: k.strong,
      borderRadius: BorderRadius.circular(k.radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(openRecap(context, store)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recap minggumu', style: k.display.copyWith(fontSize: 24, height: 1.1, color: k.onStrong)),
                    const SizedBox(height: 4),
                    Text('${d.range}. ${d.totalDone} tugas, ${d.cups} cangkir.', style: TextStyle(color: k.onStrong, fontSize: 13, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: k.onStrong, shape: BoxShape.circle),
                child: Icon(Icons.play_arrow_rounded, color: k.strong, size: 30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
