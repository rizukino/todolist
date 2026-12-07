import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/care.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../domain/wellness.dart';
import '../theme/beres_theme.dart';
import '../platform/notify.dart';
import '../platform/steps.dart';
import 'breathe.dart';
import 'water_screen.dart';
import 'widgets.dart';

Color _textStrong(BeresTokens k) => k.isDark ? k.primary : k.strong;

BoxDecoration _flatCard(BeresTokens k) => BoxDecoration(
  color: k.surface,
  borderRadius: BorderRadius.circular(k.radius),
  border: Border.all(color: k.line),
);

const _cardTitle = TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5);

/// Ikon tiap kesibukan di kenalan dan kartu saran tugas pertama.
const areaIcons = {
  'kuliah': Icons.school_rounded,
  'kerja': Icons.work_rounded,
  'bisnis': Icons.storefront_rounded,
  'konten': Icons.photo_camera_rounded,
  'rumah': Icons.home_rounded,
  'selfcare': Icons.spa_rounded,
};

// ---------------------------------------------------------------------------
// Tingkat beban di kartu rencana
// ---------------------------------------------------------------------------

/// "Beban Sedang" dengan tiga ruas kecil. Teksnya selalu ada, ruasnya hanya pelengkap.
class LoadTag extends StatelessWidget {
  const LoadTag({super.key, required this.level});
  final LoadLevel level;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final n = level.index + 1;
    return Semantics(
      label: 'Beban ${level.label}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            AnimatedContainer(
              duration: context.motion(Motion.fast),
              width: 5,
              height: 8.0 + i * 3,
              margin: const EdgeInsets.only(right: 2.5),
              decoration: BoxDecoration(color: i < n ? (level == LoadLevel.padat ? k.late : _textStrong(k)) : k.line, borderRadius: BorderRadius.circular(1.5)),
            ),
          const SizedBox(width: 5),
          Text(
            'Beban ${level.label}',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: level == LoadLevel.padat ? k.late : k.muted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tawaran hari berat
// ---------------------------------------------------------------------------

String _heavyTitle(BeresThemeId voice, int n) => switch (voice) {
  BeresThemeId.mekar => 'Hari ini berat. Geser $n tugas ke besok?',
  BeresThemeId.tangguh => 'Hari ini berat. Pindahkan $n misi ke besok?',
  BeresThemeId.kalem => 'Hari ini berat. Mau geser $n tugas ke besok?',
};

String _heavyBody(BeresThemeId voice) => switch (voice) {
  BeresThemeId.mekar => 'Yang penting tetap di sini. Sisanya bisa menunggu satu hari.',
  BeresThemeId.tangguh => 'Misi prioritas tetap jalan. Sisanya menyusul besok.',
  BeresThemeId.kalem => 'Yang penting tetap di sini. Tidak apa-apa pelan hari ini.',
};

class HeavyDayCard extends StatelessWidget {
  const HeavyDayCard({super.key, required this.store, required this.tasks});
  final BeresStore store;
  final List<Task> tasks;

  void _shift(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final undo = store.shiftToTomorrow(tasks);
    store.dismiss('geser');
    HapticFeedback.mediumImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,

          content: Text('${undo.length} ${BeresTokens.of(context).voice == BeresThemeId.tangguh ? 'misi' : 'tugas'} pindah ke besok.'),
          action: SnackBarAction(label: 'Urungkan', onPressed: () => store.undoShift(undo)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(k.tertiary.withValues(alpha: k.isDark ? .14 : .3), k.bg),
        borderRadius: BorderRadius.circular(k.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_heavyTitle(k.voice, tasks.length), style: _cardTitle.copyWith(color: k.ink)),
          const SizedBox(height: 4),
          Text(_heavyBody(k.voice), style: TextStyle(color: k.muted, fontSize: 13, height: 1.4)),
          const SizedBox(height: 10),
          for (final t in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(Icons.east_rounded, size: 14, color: _textStrong(k)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: k.ink, fontSize: 14, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: () => _shift(context),
                style: FilledButton.styleFrom(
                  backgroundColor: k.strong,
                  foregroundColor: k.onStrong,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                child: const Text('Geser ke besok'),
              ),
              TextButton(
                onPressed: () => store.dismiss('geser'),
                style: TextButton.styleFrom(
                  foregroundColor: k.ink,
                  minimumSize: const Size(44, 44),
                  textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                child: const Text('Biarkan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Badan hari ini
// ---------------------------------------------------------------------------

const _mealNames = ['Pagi', 'Siang', 'Malam'];

class BodyCard extends StatelessWidget {
  const BodyCard({super.key, required this.store, required this.day});
  final BeresStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final b = store.bodyOn(day);
    final isToday = day == store.today;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        s,
        style: TextStyle(color: k.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .2),
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: _flatCard(k),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isToday ? 'Badan hari ini' : 'Badan hari itu', style: _cardTitle),
          const SizedBox(height: 14),
          label('Makan'),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _Toggle(
                    label: _mealNames[i],
                    semantic: 'Makan ${_mealNames[i].toLowerCase()}',
                    on: b.meals[i],
                    onTap: () => store.updateBody(day, (x) => x.meals[i] = !x.meals[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: label('Air')),
              // Wadah air layar penuh; deretan gelas di bawahnya tetap menambah satu gelas per ketukan.
              Flexible(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => WaterScreen(store: store, day: day),
                        ),
                      ),
                      icon: const Icon(Icons.water_drop_rounded, size: 16),
                      label: const Text('Lihat wadah', maxLines: 1, overflow: TextOverflow.ellipsis),
                      style: TextButton.styleFrom(
                        foregroundColor: _textStrong(k),
                        minimumSize: const Size(44, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          _Water(store: store, day: day, glasses: b.water),
          const SizedBox(height: 16),
          label('Tidur semalam (jam)'),
          Row(
            children: [
              for (final (i, h) in sleepChoices.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _Toggle(
                    label: sleepLabel(h),
                    semantic: h == 4 ? 'Kurang dari 5 jam' : (h == 9 ? '9 jam atau lebih' : '$h jam'),
                    on: b.sleep == h,
                    compact: true,
                    onTap: () => store.updateBody(day, (x) => x.sleep = x.sleep == h ? null : h),
                  ),
                ),
              ],
            ],
          ),
          if (b.steps != null || (isToday && store.stepsAvailable)) ...[
            const SizedBox(height: 16),
            label('Langkah'),
            _Steps(store: store, steps: b.steps, canEnable: isToday && !store.stepsOn),
          ],
        ],
      ),
    );
  }
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Langkah dari sensor HP. Izin Aktivitas fisik baru diminta saat tombolnya diketuk.
class _Steps extends StatelessWidget {
  const _Steps({required this.store, required this.steps, required this.canEnable});
  final BeresStore store;
  final int? steps;
  final bool canEnable;

  Future<void> _enable(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await requestSteps()) {
      messenger.showSnackBar(const SnackBar(persist: false, content: Text('Izin Aktivitas fisik belum diberi. Bisa dinyalakan nanti di Setelan HP.')));
      return;
    }
    store.enableSteps();
    final r = await readSteps();
    if (r != null) store.recordSteps(r);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    if (canEnable) {
      return Row(
        children: [
          OutlinedButton.icon(
            onPressed: () => _enable(context),
            icon: const Icon(Icons.directions_walk_rounded, size: 18),
            label: const Text('Hitung langkah'),
            style: OutlinedButton.styleFrom(
              foregroundColor: k.ink,
              side: BorderSide(color: k.line, width: 1.4),
              minimumSize: const Size(44, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Dari sensor HP, tanpa lokasi.', style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.3)),
          ),
        ],
      );
    }
    final count = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          steps == null ? 'Belum terbaca' : '± ${_thousands(steps!)}',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: steps == null ? 14 : 18,
            color: _textStrong(k),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(steps == null ? 'Buka lagi sebentar lagi.' : 'langkah, perkiraan dari sensor HP', style: TextStyle(color: k.muted, fontSize: 12.5)),
        ),
      ],
    );
    if (!store.stepsOn || !store.stepsAvailable) return count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        count,
        MergeSemantics(
          child: InkWell(
            onTap: () => store.setStepsBackground(!store.stepsBackground),
            borderRadius: BorderRadius.circular(k.controlRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      store.stepsBackground ? 'Juga saat Beres tertutup (ada notifikasi kecil)' : 'Hanya saat Beres terbuka',
                      style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.3),
                    ),
                  ),
                  Switch(value: store.stepsBackground, onChanged: store.setStepsBackground),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.semantic, required this.on, required this.onTap, this.compact = false});
  final String label, semantic;
  final bool on, compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final r = BorderRadius.circular(k.pill ? 999 : k.tileRadius);
    return Semantics(
      button: true,
      toggled: on,
      label: semantic,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: context.motion(Motion.fast),
            curve: Motion.emphasized,
            constraints: const BoxConstraints(minHeight: 44),
            padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 8, vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? k.strong : Colors.transparent,
              borderRadius: r,
              border: Border.all(color: on ? k.strong : k.line, width: 1.4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (on && !compact) ...[Icon(Icons.check_rounded, size: 16, color: k.onStrong), const SizedBox(width: 4)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(
                      color: on ? k.onStrong : k.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Delapan gelas kecil: ketuk barisnya untuk +1, tombol minus untuk koreksi.
class _Water extends StatelessWidget {
  const _Water({required this.store, required this.day, required this.glasses});
  final BeresStore store;
  final DateTime day;
  final int glasses;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final extra = glasses - waterGoal;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Tambah segelas air. $glasses dari $waterGoal gelas',
            excludeSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(k.tileRadius),
                onTap: () {
                  HapticFeedback.lightImpact();
                  store.updateBody(day, (x) => x.water++);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  child: Row(
                    children: [
                      for (var i = 0; i < waterGoal; i++)
                        Expanded(
                          child: Center(
                            child: _Glass(full: i < glasses, index: i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 52,
          child: Text(
            extra > 0 ? '$waterGoal+$extra' : '$glasses/$waterGoal',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _textStrong(k), fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
        IconButton(
          tooltip: 'Kurangi segelas',
          onPressed: glasses == 0 ? null : () => store.updateBody(day, (x) => x.water--),
          icon: const Icon(Icons.remove_rounded, size: 20),
          style: IconButton.styleFrom(
            minimumSize: const Size(44, 44),
            foregroundColor: k.ink,
            side: BorderSide(color: k.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
          ),
        ),
      ],
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.full, required this.index});
  final bool full;
  final int index;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: full ? 1 : 0),
      duration: context.motion(const Duration(milliseconds: 420)),
      curve: Motion.emphasized,
      builder: (_, v, _) => CustomPaint(size: const Size(20, 28), painter: _GlassPainter(k, v)),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.k, this.fill);
  final BeresTokens k;
  final double fill;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    Path glass(double top) => Path()
      ..moveTo(1, top)
      ..lineTo(w - 1, top)
      ..lineTo(w - 3.5, h - 1.5)
      ..quadraticBezierTo(w - 4, h, w - 5, h)
      ..lineTo(5, h)
      ..quadraticBezierTo(4, h, 3.5, h - 1.5)
      ..close();
    if (fill > 0) {
      final top = 3 + (h - 3) * (1 - fill * .86);
      c.save();
      c.clipPath(glass(1));
      c.drawRect(Rect.fromLTRB(0, top, w, h), Paint()..color = k.isDark ? k.tertiary : k.primary.withValues(alpha: .82));
      c.restore();
    }
    c.drawPath(
      glass(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = fill > .5 ? _textStrong(k) : k.muted.withValues(alpha: .55),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter o) => o.fill != fill || o.k != k;
}

// ---------------------------------------------------------------------------
// Saran hari ini
// ---------------------------------------------------------------------------

const stretchMoves = [
  'Putar bahu ke belakang 10 kali, pelan.',
  'Kaitkan jari, dorong lengan ke atas, tahan 15 detik.',
  'Miringkan kepala ke kiri lalu ke kanan, masing-masing 15 detik.',
];

class NudgeCard extends StatefulWidget {
  const NudgeCard({super.key, required this.store, required this.nudge});
  final BeresStore store;
  final Nudge nudge;

  @override
  State<NudgeCard> createState() => _NudgeCardState();
}

class _NudgeCardState extends State<NudgeCard> {
  bool _open = false;

  @override
  void didUpdateWidget(NudgeCard old) {
    super.didUpdateWidget(old);
    if (old.nudge != widget.nudge) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final s = widget.store;
    void close() => s.dismiss(widget.nudge.name);
    final (icon, title, body, action, onAction) = switch (widget.nudge) {
      Nudge.napas => (Icons.air_rounded, 'Napas 2 menit', 'Hari terasa berat? Tarik napas pelan bersama uap teh.', 'Mulai', () => openBreathing(context)),
      Nudge.minum => (
        Icons.water_drop_outlined,
        'Minum segelas dulu',
        'Sudah sore dan baru ${s.bodyOn(s.today).water} gelas hari ini.',
        'Sudah, catat segelas',
        () {
          s.updateBody(s.today, (b) => b.water++);
          close();
        },
      ),
      Nudge.makanSiang => (
        Icons.restaurant_rounded,
        'Makan siang dulu',
        'Tugasnya bisa menunggu, perutmu jangan.',
        'Sudah makan',
        () => s.updateBody(s.today, (b) => b.meals[1] = true),
      ),
      Nudge.peregangan => (
        Icons.accessibility_new_rounded,
        'Peregangan 5 menit',
        'Harinya padat. Tiga gerakan kecil supaya badan tidak kaku.',
        _open ? 'Sudah' : 'Lihat gerakan',
        () => _open ? close() : setState(() => _open = true),
      ),
      Nudge.jalan => (
        Icons.directions_walk_rounded,
        'Jalan kaki 10 menit sore ini',
        'Kamu sudah fokus hari ini. Gerak sebentar bikin kepala segar lagi.',
        'Oke',
        close,
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 12),
      decoration: _flatCard(k),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: Color.alphaBlend(k.tertiary.withValues(alpha: k.isDark ? .18 : .4), k.bg),
              borderRadius: BorderRadius.circular(k.pill ? 999 : k.tileRadius),
            ),
            child: Icon(icon, size: 21, color: _textStrong(k)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(title, style: _cardTitle.copyWith(fontSize: 15)),
                ),
                const SizedBox(height: 3),
                Text(body, style: TextStyle(color: k.muted, fontSize: 13, height: 1.4)),
                AnimatedSize(
                  duration: context.motion(Motion.fast),
                  curve: Motion.emphasized,
                  alignment: Alignment.topCenter,
                  child: !_open
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (i, m) in stretchMoves.indexed)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        child: Text(
                                          '${i + 1}',
                                          style: TextStyle(fontWeight: FontWeight.w800, color: _textStrong(k), fontSize: 13.5),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(m, style: TextStyle(color: k.ink, fontSize: 13.5, height: 1.4)),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: _textStrong(k),
                    minimumSize: const Size(44, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                    alignment: Alignment.centerLeft,
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  child: Text(action),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tutup saran',
            onPressed: close,
            icon: Icon(Icons.close_rounded, size: 18, color: k.muted),
            style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pola kamu (Saya)
// ---------------------------------------------------------------------------

IconData _patternIcon(String key) => switch (key) {
  'beban' => Icons.stacked_line_chart_rounded,
  'fokus' => Icons.schedule_rounded,
  'air' => Icons.water_drop_outlined,
  'tidur' => Icons.bedtime_outlined,
  _ => Icons.restaurant_rounded,
};

class PatternsCard extends StatelessWidget {
  const PatternsCard({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final list = store.patterns;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: _flatCard(k),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pola kamu', style: _cardTitle),
          const SizedBox(height: 2),
          Text('Dari 28 hari terakhir, dihitung di HP ini saja.', style: TextStyle(color: k.muted, fontSize: 12.5)),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Text('Isi mood dan badan beberapa hari lagi, polanya muncul di sini.', style: TextStyle(color: k.ink, fontSize: 14, height: 1.45))
          else
            for (final p in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_patternIcon(p.key), size: 20, color: _textStrong(k)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(p.text, style: TextStyle(color: k.ink, fontSize: 14, height: 1.45)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Pengingat badan di Saya: makan, minum air, tidur. Muncul sebagai notifikasi HP, juga saat Beres tertutup.
class CareRemindersCard extends StatelessWidget {
  const CareRemindersCard({super.key, required this.store});
  final BeresStore store;

  Future<void> _set(BuildContext context, CareSettings next) async {
    final messenger = ScaffoldMessenger.of(context);
    final turningOn = next.any && !store.care.any;
    if (turningOn && notifySupported && !await notifyGranted()) {
      store.markNotifyAsked();
      if (!await requestNotify()) {
        messenger.showSnackBar(const SnackBar(persist: false, content: Text('Notifikasi belum diizinkan. Nyalakan di Setelan HP, Aplikasi, Beres.')));
        return;
      }
    }
    store.setCare(next);
  }

  Future<void> _pickSleep(BuildContext context) async {
    final c = store.care;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: c.sleepAt ~/ 60, minute: c.sleepAt % 60),
      helpText: 'Jam pengingat tidur',
    );
    if (t != null && context.mounted) await _set(context, c.copyWith(sleepAt: t.hour * 60 + t.minute, sleep: true));
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final c = store.care;
    Widget row(IconData icon, String title, String when, bool on, ValueChanged<bool> set, {VoidCallback? onTap}) => MergeSemantics(
      child: ListTile(
        leading: Icon(icon, color: on ? k.primary : k.muted),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(when, style: TextStyle(color: k.muted, fontSize: 13)),
        trailing: Switch(value: on, onChanged: set),
        onTap: onTap ?? () => set(!on),
      ),
    );
    return BeresCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(Icons.restaurant_rounded, 'Makan', mealTimes.map((m) => formatJam(m.$1)).join(', '), c.meals, (v) => _set(context, c.copyWith(meals: v))),
          Divider(height: 1, color: k.line),
          row(
            Icons.water_drop_rounded,
            'Minum air',
            'Tiap 2 jam, ${formatJam(waterTimes.first)} sampai ${formatJam(waterTimes.last)}',
            c.water,
            (v) => _set(context, c.copyWith(water: v)),
          ),
          Divider(height: 1, color: k.line),
          row(
            Icons.bedtime_rounded,
            'Tidur',
            '${formatJam(c.sleepAt)}, ketuk untuk ganti jam',
            c.sleep,
            (v) => _set(context, c.copyWith(sleep: v)),
            onTap: () => _pickSleep(context),
          ),
          if (!notifySupported)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text('Notifikasinya muncul di aplikasi Android.', style: TextStyle(color: k.muted, fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}
