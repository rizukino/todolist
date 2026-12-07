import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_build.dart';

import '../data/store.dart';
import '../domain/habit.dart';
import '../domain/holidays.dart';
import '../domain/recurrence.dart';
import '../audio/ambient.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'celebration.dart';
import 'recap.dart';
import 'streak_ui.dart';
import 'tea.dart';
import 'widget_preview.dart';
import 'home_screen.dart';
import 'today.dart';
import 'wellness_ui.dart';
import 'widgets.dart';

TextStyle _title(BeresTokens k) => k.display.copyWith(color: k.ink, height: 1.08);
Color _strongText(BeresTokens k) => k.isDark ? k.primary : k.strong;

/// Kotak angka ringkas (statistik).
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Expanded(
      child: BeresCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: k.display.copyWith(fontSize: 26, color: k.ink)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: k.muted, height: 1.25)),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Kalender
// ======================================================================

class CalendarView extends StatefulWidget {
  const CalendarView({super.key, required this.store});
  final BeresStore store;

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late DateTime _month = DateTime(widget.store.today.year, widget.store.today.month);
  late DateTime _day = widget.store.today;

  void _shift(int m) => setState(() => _month = DateTime(_month.year, _month.month + m));

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context), store = widget.store, today = store.today;
    final first = _month, lead = first.weekday - 1, days = DateTime(first.year, first.month + 1, 0).day;
    final holiday = holidayOn(_day);
    final tasks = store.tasksOn(_day);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        Row(
          children: [
            Expanded(child: Text('${bulanNama[_month.month - 1]} ${_month.year}', style: _title(k))),
            IconButton(tooltip: 'Bulan sebelumnya', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
            IconButton(tooltip: 'Bulan berikutnya', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
          ],
        ),
        const SizedBox(height: 12),
        BeresCard(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: AnimatedSwitcher(
            duration: context.motion(Motion.fast),
            switchInCurve: Motion.emphasized,
            transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
            child: Column(
              key: ValueKey(_month),
              children: [
                Row(
                  children: [
                    for (final h in const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                      Expanded(
                        child: Center(
                          child: Text(
                            h,
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: k.muted),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                LayoutBuilder(
                  builder: (context, box) {
                    final cw = box.maxWidth / 7, ch = cw / .92;
                    final inMonth = _day.year == first.year && _day.month == first.month, idx = lead + _day.day - 1;
                    return Stack(
                      children: [
                        // Lingkaran pilihan meluncur ke tanggal yang diketuk.
                        AnimatedPositioned(
                          duration: context.motion(Motion.slide),
                          curve: Motion.spring,
                          left: (idx % 7) * cw + (cw - 38) / 2,
                          top: (idx ~/ 7) * ch + (ch - 38) / 2,
                          width: 38,
                          height: 38,
                          child: AnimatedOpacity(
                            duration: context.motion(Motion.fast),
                            opacity: inMonth ? 1 : 0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: k.strong,
                                shape: k.pill ? BoxShape.circle : BoxShape.rectangle,
                                borderRadius: k.pill ? null : BorderRadius.circular(k.checkRadius),
                              ),
                            ),
                          ),
                        ),
                        GridView.count(
                          crossAxisCount: 7,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: .92,
                          children: [
                            for (var i = 0; i < lead; i++) const SizedBox(),
                            for (var d = 1; d <= days; d++) _dayCell(k, DateTime(first.year, first.month, d), today),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(formatTanggal(_day), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            TextButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
              style: TextButton.styleFrom(foregroundColor: _strongText(k)),
            ),
          ],
        ),
        if (holiday != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              holiday.$2 ? 'Cuti bersama: ${holiday.$1}' : 'Libur nasional: ${holiday.$1}',
              style: TextStyle(color: k.late, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        if (!_day.isAfter(today))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BeresCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_day == today ? BeresCopy.of(k.voice).moodPrompt : 'Mood hari itu', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 4),
                  MoodRow(store: store, day: _day),
                ],
              ),
            ),
          ),
        if (tasks.isEmpty) Text('Belum ada tugas di tanggal ini.', style: TextStyle(color: k.muted)),
        for (final t in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: TaskTile(store: store, task: t),
          ),
      ],
    );
  }

  Widget _dayCell(BeresTokens k, DateTime d, DateTime today) {
    final sel = d == _day, isToday = d == today, hol = holidayOn(d), dot = widget.store.hasOpenTasksOn(d);
    final color = sel ? k.onStrong : (hol != null || d.weekday == 7 ? k.late : k.ink);
    return Semantics(
      button: true,
      selected: sel,
      label: '${formatTanggal(d)}${hol != null ? ', ${hol.$1}' : ''}${dot ? ', ada tugas' : ''}',
      child: GestureDetector(
        onTap: () => setState(() => _day = d),
        child: Center(
          child: AnimatedContainer(
            duration: context.motion(Motion.fast),
            curve: Motion.emphasized,
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: k.pill ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: k.pill ? null : BorderRadius.circular(k.checkRadius),
              border: isToday && !sel ? Border.all(color: k.primary, width: 1.5) : null,
            ),
            // Angka di tengah, titik tugas menempel di bawah; tetap muat saat huruf diperbesar.
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AnimatedDefaultTextStyle(
                  duration: context.motion(Motion.fast),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isToday || sel ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                    fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                  ),
                  child: Text('${d.day}'),
                ),
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(color: dot ? (sel ? k.onStrong : k.primary) : Colors.transparent, shape: BoxShape.circle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final c = TextEditingController();
    final k = BeresTokens.of(context);
    void save(BuildContext ctx) {
      if (c.text.trim().isNotEmpty) widget.store.addText(c.text, day: _day);
      Navigator.pop(ctx);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: k.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tugas untuk ${formatTanggal(_day)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            TextField(
              controller: c,
              autofocus: true,
              inputFormatters: [LengthLimitingTextInputFormatter(500)],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => save(ctx),
              decoration: const InputDecoration(hintText: 'Misal: rapat vendor jam 10'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: k.strong, foregroundColor: k.onStrong),
                onPressed: () => save(ctx),
                child: const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Fokus (Pomodoro)
// ======================================================================

/// Timer fokus hidup di HomeScreen, supaya tetap jalan saat pindah tab.
class FocusTimer extends ChangeNotifier {
  int minutes = 25;
  String? taskId;
  DateTime? _endsAt;
  Duration? _pausedLeft;
  Timer? _tick;
  void Function(int minutes, String? taskId)? onDone;

  bool get running => _endsAt != null;
  bool get paused => _pausedLeft != null;
  bool get active => running || paused;

  Duration get left {
    if (_pausedLeft != null) return _pausedLeft!;
    if (_endsAt == null) return Duration(minutes: minutes);
    final d = _endsAt!.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  double get progress => 1 - left.inMilliseconds / Duration(minutes: minutes).inMilliseconds;

  String get label {
    final s = left.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void setTask(String? id) {
    taskId = id;
    notifyListeners();
  }

  /// Suara latar: diputar berulang selama sesi berjalan; saat belum berjalan, memilih suara memutar contoh singkat.
  final ambient = Ambient(Ambient.backendFactory());
  String sound = 'hening';
  double volume = .7;

  /// Dipanggil setiap suara atau volume berganti (untuk disimpan).
  void Function(String sound, double volume)? onAudioChanged;

  void setSound(String s) {
    sound = s;
    if (s == 'hening') {
      ambient.stop();
    } else if (running) {
      ambient.play(s, volume);
    } else {
      ambient.preview(s, volume);
    }
    onAudioChanged?.call(sound, volume);
    notifyListeners();
  }

  void setVolume(double v) {
    volume = v.clamp(0, 1);
    ambient.setVolume(volume);
    onAudioChanged?.call(sound, volume);
    notifyListeners();
  }

  /// Menit yang sudah dijalani di sesi ini (dibulatkan ke bawah).
  int get elapsedMinutes => (Duration(minutes: minutes) - left).inSeconds ~/ 60;

  /// Akhiri sesi sekarang. Waktu yang sudah dijalani tetap dicatat kalau minimal 1 menit.
  void finishEarly() {
    final m = elapsedMinutes, id = taskId;
    stop();
    if (m >= 1) onDone?.call(m, id);
  }

  void setMinutes(int m) {
    if (active) return;
    minutes = m;
    notifyListeners();
  }

  void start() {
    spilled = false;
    _endsAt = DateTime.now().add(_pausedLeft ?? Duration(minutes: minutes));
    _pausedLeft = null;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (left == Duration.zero) {
        _finish();
      } else {
        notifyListeners();
      }
    });
    if (sound != 'hening') ambient.play(sound, volume);
    notifyListeners();
  }

  void pause() {
    _pausedLeft = left;
    _endsAt = null;
    _tick?.cancel();
    ambient.stop();
    notifyListeners();
  }

  void stop() {
    _endsAt = null;
    _pausedLeft = null;
    _tick?.cancel();
    ambient.stop();
    notifyListeners();
  }

  /// Batalkan tanpa mencatat: tehnya tumpah.
  bool spilled = false;
  int spillCount = 0;
  double spillFrom = 0;

  void cancel() {
    // Sesi yang sempat jalan selalu meninggalkan sedikit teh untuk tumpah.
    spilled = active;
    spillFrom = active ? max(progress, .12) : 0;
    spillCount++;
    stop();
  }

  void _finish() {
    final id = taskId;
    stop();
    onDone?.call(minutes, id);
  }

  @override
  void dispose() {
    _tick?.cancel();
    ambient.dispose();
    super.dispose();
  }
}

/// Suara latar di Fokus: (kunci, label, ikon).
const focusSounds = [
  ('hening', 'Hening', Icons.volume_off_rounded),
  ('hujan', 'Hujan', Icons.water_drop_outlined),
  ('hutan', 'Hutan', Icons.forest_outlined),
  ('ombak', 'Ombak', Icons.waves_rounded),
  ('kafe', 'Kafe', Icons.local_cafe_outlined),
];

class FocusView extends StatelessWidget {
  const FocusView({super.key, required this.store, required this.timer});
  final BeresStore store;
  final FocusTimer timer;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([timer, store]),
      builder: (context, _) {
        final today = store.today;
        final sessions = store.focus.where((f) => dateOnly(f.end) == today).toList().reversed.toList();
        final open = store.openTasks.take(12).toList();
        final selectedId = open.any((t) => t.id == timer.taskId) ? timer.taskId : null;
        final task = selectedId == null ? null : store.byId(selectedId);
        final big = BorderRadius.circular(k.controlRadius);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          children: [
            Text('Fokus', style: _title(k)),
            const SizedBox(height: 4),
            Text(
              task == null ? 'Satu tugas, satu sesi. Ponsel boleh ditaruh dulu.' : 'Sedang dikerjakan: ${task.title}',
              style: TextStyle(color: k.muted, height: 1.35),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 240,
                height: 196,
                child: TeaCup(
                  level: timer.active ? .06 + .94 * timer.progress : 0, // sesi berjalan langsung punya dasar teh tipis
                  running: timer.running,
                  spillCount: timer.spillCount,
                  spillFrom: timer.spillFrom,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timer.label,
                          style: k.display.copyWith(fontSize: 50, height: 1.05, color: k.ink, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            timer.running
                                ? 'Teh sedang diseduh'
                                : timer.paused
                                ? 'Dijeda, tehnya menunggu'
                                : timer.spilled
                                ? 'Tehnya tumpah. Seduh lagi kapan saja.'
                                : 'Cangkir siap diisi',
                            style: TextStyle(color: k.muted, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 22),
                    // Tombol besar: mulai, jeda, lanjut.
                    Semantics(
                      button: true,
                      label: timer.running ? 'Jeda' : (timer.paused ? 'Lanjut' : 'Mulai fokus'),
                      excludeSemantics: true,
                      child: Material(
                        color: k.strong,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: timer.running ? timer.pause : timer.start,
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: AnimatedSwitcher(
                              duration: context.motion(Motion.fast),
                              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                              child: Icon(
                                timer.running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                key: ValueKey(timer.running),
                                size: 34,
                                color: k.onStrong,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            AnimatedOpacity(
              duration: context.motion(Motion.fast),
              opacity: timer.active ? .45 : 1,
              child: IgnorePointer(
                ignoring: timer.active,
                child: Segmented<int>(
                  values: const [15, 25, 50],
                  labels: const ['15 menit', '25 menit', '50 menit'],
                  selected: timer.minutes,
                  onChanged: timer.setMinutes,
                ),
              ),
            ),
            const SizedBox(height: 10),
            BeresCard(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  isExpanded: true,
                  value: selectedId,
                  hint: Text('Pilih tugas (opsional)', style: TextStyle(color: k.muted)),
                  dropdownColor: k.surface,
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Tanpa tugas')),
                    for (final t in open)
                      DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(t.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: timer.active ? null : timer.setTask,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SectionLabel('Suara latar'),
            _SoundPicker(selected: timer.sound, onChanged: timer.setSound),
            const SizedBox(height: 6),
            if (timer.sound == 'hening')
              Text('Ketuk suara untuk mendengar contoh. Selama sesi, suaranya berputar terus.', style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.35))
            else
              Row(
                children: [
                  Icon(Icons.volume_down_rounded, color: k.muted, size: 20),
                  Expanded(
                    child: Slider(
                      value: timer.volume,
                      onChanged: timer.setVolume,
                      activeColor: _strongText(k),
                      inactiveColor: k.line,
                      semanticFormatterCallback: (v) => 'Volume ${(v * 100).round()} persen',
                    ),
                  ),
                  Icon(Icons.volume_up_rounded, color: k.muted, size: 20),
                ],
              ),
            // Tombol lebar hanya muncul selama sesi berjalan; memulai cukup dari tombol di tengah cincin.
            if (timer.active) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: k.strong,
                    foregroundColor: k.onStrong,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: big),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                  ),
                  onPressed: timer.finishEarly,
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: Text(timer.elapsedMinutes >= 1 ? 'Selesai sesi (${timer.elapsedMinutes} menit)' : 'Selesai sesi'),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: timer.cancel,
                  style: TextButton.styleFrom(foregroundColor: k.muted, minimumSize: const Size(44, 44)),
                  child: const Text('Batalkan tanpa mencatat', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
            const SizedBox(height: 22),
            SectionLabel('Hari ini', trailing: '${store.focusMinutesOn(today)} menit'),
            if (sessions.isEmpty) Text('Belum ada sesi fokus hari ini.', style: TextStyle(color: k.muted)),
            for (final f in sessions)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: BeresCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      Icon(Icons.emoji_food_beverage_outlined, size: 18, color: k.isDark ? k.primary : k.strong),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(f.taskTitle ?? 'Sesi fokus', style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text('${f.minutes} menit · ${formatJam(f.end.hour * 60 + f.end.minute)}', style: TextStyle(color: k.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Lima pilihan suara dengan bayangan yang meluncur ke pilihan aktif.
class _SoundPicker extends StatelessWidget {
  const _SoundPicker({required this.selected, required this.onChanged});
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final idx = max(0, focusSounds.indexWhere((s) => s.$1 == selected));
    final h = max(72.0, MediaQuery.textScalerOf(context).scale(12) * 1.5 + 50);
    return LayoutBuilder(
      builder: (context, box) {
        final slot = box.maxWidth / focusSounds.length;
        const gap = 3.0;
        return Container(
          height: h,
          decoration: BoxDecoration(
            color: k.surface,
            borderRadius: BorderRadius.circular(k.radius),
            border: Border.all(color: k.line),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedPositioned(
                duration: context.motion(Motion.slide),
                curve: Motion.spring,
                left: slot * idx + gap,
                width: slot - gap * 2,
                top: gap,
                bottom: gap,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(max(0, k.radius - gap))),
                ),
              ),
              Row(
                children: [
                  for (final (i, s) in focusSounds.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == idx,
                        label: 'Suara ${s.$2}',
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(k.radius),
                          onTap: () => onChanged(s.$1),
                          child: TweenAnimationBuilder<Color?>(
                            tween: ColorTween(end: i == idx ? k.onStrong : k.muted),
                            duration: context.motion(Motion.fast),
                            builder: (_, c, _) => FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(s.$3, size: 22, color: c),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.$2,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c),
                                  ),
                                ],
                              ),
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

// ======================================================================
// Kebiasaan
// ======================================================================

const habitIcons = [
  Icons.water_drop_rounded,
  Icons.fitness_center_rounded,
  Icons.menu_book_rounded,
  Icons.bedtime_rounded,
  Icons.self_improvement_rounded,
  Icons.directions_walk_rounded,
];
const _habitPresets = [
  ('Minum 8 gelas air', 0),
  ('Olahraga 30 menit', 1),
  ('Baca 10 halaman', 2),
  ('Ngaji 1 halaman', 4),
  ('Jalan 5.000 langkah', 5),
  ('Tidur 7 jam', 3),
];
const _hariSingkat = ['Sn', 'Sl', 'Rb', 'Km', 'Jm', 'Sb', 'Mg'];

class HabitsView extends StatelessWidget {
  const HabitsView({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context), today = store.today;
    final doneToday = store.habits.where((h) => h.doneOn(today)).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        Text('Kebiasaan', style: _title(k)),
        const SizedBox(height: 4),
        Text(
          store.habits.isEmpty ? 'Mulai dari satu kebiasaan kecil.' : '$doneToday dari ${store.habits.length} sudah hari ini.',
          style: TextStyle(color: k.muted),
        ),
        const SizedBox(height: 16),
        for (final o in store.habitOffers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _HabitOffer(store: store, offer: o),
          ),
        for (final h in store.habits)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _HabitCard(store: store, habit: h),
          ),
        if (store.habits.isEmpty) ...[
          Text(
            'Pilih satu untuk mulai. Yang bertanda Badan tercentang sendiri dari catatan air, langkah, atau tidur.',
            style: TextStyle(color: k.muted, fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (name, ic) in _habitPresets)
                ActionChip(
                  avatar: Icon(habitIcons[ic], size: 16, color: k.primary),
                  label: Text(habitAutoFor(name) == null ? name : '$name · Badan'),
                  onPressed: () => store.addHabit(name, ic),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _strongText(k),
            side: BorderSide(color: k.line),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
          ),
          onPressed: () => _addHabit(context, store),
          icon: const Icon(Icons.add_rounded),
          label: Text(store.habits.isEmpty ? 'Tulis sendiri' : 'Tambah kebiasaan', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// "Kamu minum 8 gelas di 5 dari 7 hari terakhir. Jadikan kebiasaan?" — dari catatan Badan, bukan tebakan.
class _HabitOffer extends StatelessWidget {
  const _HabitOffer({required this.store, required this.offer});
  final BeresStore store;
  final ({String auto, String name, int icon, int days}) offer;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final why = habitAutos[offer.auto]!.why;
    return BeresCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(habitIcons[offer.icon], size: 18, color: k.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(offer.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Kamu sudah $why di ${offer.days} dari 7 hari terakhir. Jadikan kebiasaan? Nanti tercentang sendiri.',
            style: TextStyle(color: k.muted, fontSize: 13, height: 1.35),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: () => store.dismiss('habit_${offer.auto}'), child: const Text('Nanti')),
              TextButton(
                onPressed: () => store.addHabit(offer.name, offer.icon, auto: offer.auto),
                child: const Text('Jadikan kebiasaan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({required this.store, required this.habit});
  final BeresStore store;
  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context), today = store.today, h = habit, streak = h.streak(today);
    return BeresCard(
      padding: const EdgeInsets.fromLTRB(4, 6, 12, 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(k.radius),
        onTap: () => _habitDetail(context, store, h),
        child: Column(
          children: [
            Row(
              children: [
                BeresCheck(
                  value: h.doneOn(today),
                  label: h.name,
                  onChanged: (pos) {
                    final was = h.doneOn(today);
                    if (!store.toggleHabit(h.id)) return _autoNote(context, h);
                    if (!was) CelebrationLayer.of(context).burst(pos, small: true);
                  },
                ),
                Icon(habitIcons[h.icon % habitIcons.length], size: 18, color: k.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      if (h.auto != null) Text('Tercentang sendiri dari Badan', style: TextStyle(color: k.muted, fontSize: 11.5)),
                    ],
                  ),
                ),
                if (streak > 0) ...[
                  Icon(Icons.local_fire_department_rounded, size: 18, color: k.accent),
                  Text(
                    ' $streak hari',
                    style: TextStyle(fontWeight: FontWeight.w700, color: k.ink, fontSize: 13),
                  ),
                ],
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: [
                  for (final d in store.last7)
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (!store.toggleHabit(h.id, d)) _autoNote(context, h);
                        },
                        child: Column(
                          children: [
                            Text(
                              _hariSingkat[d.weekday - 1],
                              style: TextStyle(fontSize: 10.5, color: k.muted, fontWeight: d == today ? FontWeight.w800 : FontWeight.w500),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: context.motion(Motion.fast),
                              curve: Motion.emphasized,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(color: h.doneOn(d) ? k.primary : k.line, borderRadius: BorderRadius.circular(4)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _autoNote(BuildContext context, Habit h) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text('Tercentang dari catatan Badan (${habitAutos[h.auto]?.why ?? h.name}).')));
}

Future<void> _habitDetail(BuildContext context, BeresStore store, Habit h) async {
  final k = BeresTokens.of(context), today = store.today;
  // 12 minggu terakhir, kolom = minggu, baris = Senin..Minggu.
  final start = today.subtract(Duration(days: 7 * 11 + today.weekday - 1));
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: k.surface,
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(h.name, style: k.display.copyWith(fontSize: 26, color: k.ink)),
            const SizedBox(height: 4),
            Text('Beruntun ${h.streak(today)} hari · terbaik ${h.bestStreak()} hari · total ${h.done.length} kali', style: TextStyle(color: k.muted)),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 12 / 7,
              child: Row(
                children: [
                  for (var w = 0; w < 12; w++)
                    Expanded(
                      child: Column(
                        children: [
                          for (var d = 0; d < 7; d++)
                            Expanded(
                              child: Builder(
                                builder: (_) {
                                  final day = DateTime(start.year, start.month, start.day + w * 7 + d);
                                  final future = day.isAfter(today);
                                  return Container(
                                    margin: const EdgeInsets.all(1.5),
                                    decoration: BoxDecoration(
                                      color: future ? Colors.transparent : (h.doneOn(day) ? k.primary : k.line),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('12 minggu terakhir. Kotak berwarna = dilakukan.', style: TextStyle(fontSize: 12, color: k.muted)),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: k.late, padding: EdgeInsets.zero),
              onPressed: () {
                final messenger = ScaffoldMessenger.of(context);
                final at = store.removeHabit(h.id);
                Navigator.pop(ctx);
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      persist: false,

                      content: Text('${h.name} dihapus'),
                      action: SnackBarAction(label: 'Batalkan', onPressed: () => store.restoreHabit(h, at)),
                    ),
                  );
              },
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Hapus kebiasaan'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _addHabit(BuildContext context, BeresStore store) async {
  final k = BeresTokens.of(context);
  final c = TextEditingController();
  var icon = 0;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: k.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        void save() {
          if (c.text.trim().isNotEmpty) store.addHabit(c.text, icon);
          Navigator.pop(ctx);
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kebiasaan baru', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (name, ic) in _habitPresets)
                    ToggleChip(
                      label: name,
                      on: c.text == name,
                      onTap: () => set(() {
                        c.text = name;
                        icon = ic;
                      }),
                    ),
                ],
              ),
              TextField(
                controller: c,
                onChanged: (_) => set(() {}),
                onSubmitted: (_) => save(),
                decoration: const InputDecoration(hintText: 'Atau tulis sendiri'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (i, ic) in habitIcons.indexed)
                    IconButton(
                      tooltip: 'Ikon ${i + 1}',
                      isSelected: icon == i,
                      onPressed: () => set(() => icon = i),
                      icon: Icon(ic, color: icon == i ? k.onStrong : k.muted),
                      style: IconButton.styleFrom(backgroundColor: icon == i ? k.strong : Colors.transparent),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: k.strong, foregroundColor: k.onStrong),
                  onPressed: save,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

// ======================================================================
// Saya
// ======================================================================

class MeView extends StatelessWidget {
  const MeView({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final week = store.last7;
    final doneWeek = week.fold(0, (a, d) => a + store.doneOn(d));
    final focusWeek = week.fold(0, (a, d) => a + store.focusMinutesOn(d));
    final counts = [for (final d in week) store.doneOn(d)];
    final top = max(1, counts.fold(0, max));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        GestureDetector(
          onTap: () => editName(context, store),
          child: Text(store.userName.trim().isEmpty ? 'Saya' : store.userName.trim(), style: _title(k)),
        ),
        const SizedBox(height: 4),
        Text('Ringkasan 7 hari terakhir', style: TextStyle(color: k.muted)),
        const SizedBox(height: 14),
        RecapBanner(store: store),
        const SizedBox(height: 10),
        Row(
          children: [
            _Stat('$doneWeek', 'tugas beres'),
            const SizedBox(width: 8),
            _Stat(focusWeek >= 60 ? '${(focusWeek / 60).toStringAsFixed(1).replaceAll('.', ',')} j' : '$focusWeek m', 'waktu fokus'),
            const SizedBox(width: 8),
            _Stat('${store.streak.count}', 'hari beruntun'),
          ],
        ),
        const SizedBox(height: 10),
        BeresCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tugas beres per hari', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              SizedBox(
                // 60 untuk batang + tempat dua baris angka/label yang ikut ukuran huruf.
                height: 60 + MediaQuery.textScalerOf(context).scale(11) * 2.8 + 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, d) in week.indexed)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${counts[i]}',
                              style: TextStyle(fontSize: 11, color: k.muted, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 3),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: counts[i] / top),
                              duration: context.motion(const Duration(milliseconds: 600)),
                              curve: Motion.emphasized,
                              builder: (_, v, _) => Container(
                                height: max(4, 56 * v),
                                margin: const EdgeInsets.symmetric(horizontal: 7),
                                decoration: BoxDecoration(
                                  color: d == store.today ? k.primary : k.primary.withValues(alpha: .35),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(_hariSingkat[d.weekday - 1], style: TextStyle(fontSize: 11, color: k.muted)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        StreakCard(store: store),
        const SizedBox(height: 10),
        TeaShelf(store: store),
        const SizedBox(height: 10),
        MoodWeekCard(store: store),
        const SizedBox(height: 10),
        PatternsCard(store: store),
        const SizedBox(height: 20),
        const SectionLabel('Pengingat badan'),
        CareRemindersCard(store: store),
        const SizedBox(height: 20),
        const SectionLabel('List'),
        ListsCard(store: store),
        const SizedBox(height: 20),
        const SectionLabel('Widget layar utama'),
        HomeWidgetPreview(store: store),
        const SizedBox(height: 20),
        const SectionLabel('Pengaturan'),
        BeresCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.badge_rounded, color: k.muted),
                title: const Text('Nama', style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text(store.userName.trim().isEmpty ? 'Belum diisi' : store.userName.trim(), style: TextStyle(color: k.muted)),
                onTap: () => editName(context, store),
              ),
              Divider(height: 1, color: k.line),
              ListTile(
                leading: Icon(Icons.chat_bubble_outline_rounded, color: k.muted),
                title: const Text('Gaya bahasa', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Cara aplikasi menyapamu', style: TextStyle(fontSize: 12, color: k.muted)),
                trailing: Text(store.voice.voiceLabel, style: TextStyle(color: k.muted)),
                onTap: () => _pickVoice(context, store),
              ),
              Divider(height: 1, color: k.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tema', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Hanya mengubah warna, huruf, dan bentuk.', style: TextStyle(fontSize: 12, color: k.muted)),
                    const SizedBox(height: 8),
                    Segmented<BeresThemeId>(
                      values: BeresThemeId.values,
                      labels: [for (final t in BeresThemeId.values) t.label],
                      selected: store.theme,
                      onChanged: (t) {
                        CelebrationLayer.of(context).clear();
                        store.setTheme(t);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Versi yang terpasang, supaya jelas APK mana yang sedang dibuka.
        Center(
          child: Text('Beres $appBuild', style: TextStyle(fontSize: 12, color: k.muted)),
        ),
      ],
    );
  }
}

/// Ganti gaya bahasa tanpa mengubah tema.
Future<void> _pickVoice(BuildContext context, BeresStore store) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: BeresTokens.of(context).surface,
  showDragHandle: true,
  builder: (ctx) {
    final k = BeresTokens.of(ctx);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text('Gaya bahasa', style: k.display.copyWith(fontSize: 24, color: k.ink)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Mengubah cara aplikasi menyapamu. Tema tetap seperti sekarang.', style: TextStyle(color: k.muted)),
            ),
            for (final g in BeresThemeId.values)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: store.voice == g,
                child: ListTile(
                  title: Text(g.voiceLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('"${BeresCopy.of(g).late(1)}"', style: TextStyle(fontSize: 12, color: k.muted)),
                  trailing: store.voice == g ? Icon(Icons.check_rounded, color: k.isDark ? k.primary : k.strong) : null,
                  onTap: () {
                    store.setVoice(g);
                    Navigator.pop(ctx);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  },
);
