import 'dart:math';

import 'habit.dart';
import 'recurrence.dart';
import 'task.dart';

// ---------------------------------------------------------------------------
// Beban hari ini (docs/spec-wellness.md, 5A)
// ---------------------------------------------------------------------------

enum LoadLevel { ringan, sedang, padat }

extension LoadLevelLabel on LoadLevel {
  String get label => switch (this) {
    LoadLevel.ringan => 'Ringan',
    LoadLevel.sedang => 'Sedang',
    LoadLevel.padat => 'Padat',
  };
}

/// Poin satu tugas yang belum beres pada [day].
/// [ignoreDone] menghitung tugas yang sudah beres juga (untuk beban yang direncanakan di hari lampau).
double taskLoad(Task t, DateTime day, {bool ignoreDone = false}) {
  if (t.done && !ignoreDone) return 0;
  var p = 1.0;
  if (t.priority == Priority.high) p += 1;
  if (!t.done && t.isOverdue(day)) p += .5;
  final left = ignoreDone ? t.subtasks.length : t.subtasks.length - t.stepsDone;
  p += min(1, left * .25);
  if ((t.dueMinutes ?? 0) >= 19 * 60) p += .5;
  return p;
}

double dayLoad(Iterable<Task> tasks, DateTime day) => tasks.fold(0.0, (a, t) => a + taskLoad(t, day));

LoadLevel loadLevel(double score) => score > 7
    ? LoadLevel.padat
    : score >= 4
    ? LoadLevel.sedang
    : LoadLevel.ringan;

/// Tugas yang ditawarkan untuk digeser ke besok saat hari berat (5B): tidak penting, tidak lewat tenggat,
/// tidak berulang; tanpa jam dulu, lalu yang langkahnya paling sedikit. Maksimal 3, berhenti saat beban turun ke Sedang.
List<Task> tasksToShift(List<Task> todays, DateTime day) {
  final candidates = todays.where((t) => !t.done && t.priority != Priority.high && !t.isOverdue(day) && !t.repeat.repeats).toList()
    ..sort((a, b) {
      final ta = a.dueMinutes == null ? 0 : 1, tb = b.dueMinutes == null ? 0 : 1;
      if (ta != tb) return ta - tb;
      return a.subtasks.length.compareTo(b.subtasks.length);
    });
  var load = dayLoad(todays, day);
  final out = <Task>[];
  for (final t in candidates) {
    if (out.length == 3 || load <= 7) break;
    out.add(t);
    load -= taskLoad(t, day);
  }
  return out;
}

// ---------------------------------------------------------------------------
// Badan hari ini (5C)
// ---------------------------------------------------------------------------

/// Catatan badan satu hari. [sleep] = jam tidur semalam (4 berarti kurang dari 5, 9 berarti 9 ke atas).
class BodyDay {
  BodyDay({List<bool>? meals, this.water = 0, this.sleep, this.steps}) : meals = meals ?? [false, false, false];

  /// Pagi, siang, malam.
  final List<bool> meals;
  int water;
  int? sleep;
  int? steps;

  int get mealCount => meals.where((m) => m).length;
  bool get isEmpty => mealCount == 0 && water == 0 && sleep == null && steps == null;

  Map<String, dynamic> toJson() => {
    'm': [for (final m in meals) m ? 1 : 0],
    'w': water,
    's': ?sleep,
    'st': ?steps,
  };

  static BodyDay fromJson(Map<String, dynamic> j) {
    final m = (j['m'] as List?)?.map((v) => v == 1 || v == true).toList();
    return BodyDay(
      meals: m != null && m.length == 3 ? m : null,
      water: ((j['w'] as num?) ?? 0).toInt().clamp(0, 30),
      sleep: (j['s'] as num?)?.toInt().clamp(4, 9),
      steps: (j['st'] as num?)?.toInt(),
    );
  }
}

const waterGoal = 8;
const sleepChoices = [4, 5, 6, 7, 8, 9];
String sleepLabel(int h) => switch (h) {
  4 => '<5',
  9 => '9+',
  _ => '$h',
};

// ---------------------------------------------------------------------------
// Pola (5D)
// ---------------------------------------------------------------------------

class MoodPattern {
  const MoodPattern(this.key, this.text);
  final String key, text;
}

String _num(double v) => v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',');

/// Bandingkan mood hari yang memenuhi [a] dengan yang memenuhi [b]; null kalau datanya belum cukup.
double? _moodGap(List<DateTime> days, Map<DateTime, int> moods, bool Function(DateTime) a, bool Function(DateTime) b) {
  final xa = [
    for (final d in days)
      if (moods[d] != null && a(d)) moods[d]!,
  ];
  final xb = [
    for (final d in days)
      if (moods[d] != null && b(d)) moods[d]!,
  ];
  if (xa.length < 3 || xb.length < 3) return null;
  double avg(List<int> x) => x.reduce((p, q) => p + q) / x.length;
  return avg(xa) - avg(xb);
}

/// Pola dari 28 hari terakhir. [loadOn] = skor beban tiap hari.
List<MoodPattern> findPatterns({
  required DateTime today,
  required Map<DateTime, int> moods,
  required Map<DateTime, BodyDay> body,
  required List<FocusSession> focus,
  required double Function(DateTime) loadOn,
}) {
  final days = [for (var i = 0; i < 28; i++) DateTime(today.year, today.month, today.day - i)];
  final out = <MoodPattern>[];

  final busy = _moodGap(days, moods, (d) => loadOn(d) > 7, (d) => loadOn(d) <= 7);
  if (busy != null && busy <= -.8) {
    out.add(MoodPattern('beban', 'Di hari padat, mood-mu rata-rata ${_num(-busy)} lebih rendah. Sisakan jeda di hari seperti itu.'));
  }

  final recent = focus.where((f) => !dateOnly(f.end).isBefore(days.last)).toList();
  if (recent.length >= 5) {
    final windows = <int, int>{};
    for (final f in recent) {
      final start = f.end.subtract(Duration(minutes: f.minutes));
      final w = start.hour ~/ 2 * 2;
      windows[w] = (windows[w] ?? 0) + 1;
    }
    final top = windows.entries.reduce((a, b) => b.value > a.value ? b : a);
    if (top.value / recent.length >= .4) {
      String hh(int h) => '${(h % 24).toString().padLeft(2, '0')}.00';
      out.add(MoodPattern('fokus', 'Kamu paling sering fokus jam ${hh(top.key)} sampai ${hh(top.key + 2)}. Taruh tugas terberat di jam itu.'));
    }
  }

  final water = _moodGap(days, moods, (d) => (body[d]?.water ?? -1) >= 6, (d) => body[d] != null && body[d]!.water < 6);
  if (water != null && water >= .6) out.add(const MoodPattern('air', 'Di hari minummu cukup, mood-mu cenderung lebih baik.'));

  // Tidur dicatat untuk malam sebelumnya, jadi dibandingkan dengan mood hari yang sama.
  final sleep = _moodGap(days, moods, (d) => (body[d]?.sleep ?? 0) >= 7, (d) => body[d]?.sleep != null && body[d]!.sleep! < 7);
  if (sleep != null && sleep >= .6) out.add(const MoodPattern('tidur', 'Setelah tidur 7 jam ke atas, mood-mu lebih baik.'));

  final meals = _moodGap(days, moods, (d) => body[d]?.mealCount == 3, (d) => body[d] != null && body[d]!.mealCount <= 1);
  if (meals != null && meals >= .6) out.add(const MoodPattern('makan', 'Di hari makanmu teratur, mood-mu lebih stabil.'));

  return out;
}

// ---------------------------------------------------------------------------
// Saran hari ini (5E)
// ---------------------------------------------------------------------------

enum Nudge { napas, minum, makanSiang, peregangan, jalan }

/// Satu saran pertama yang cocok, atau null. [dismissed] = yang sudah ditutup hari ini.
Nudge? pickNudge({required DateTime now, int? mood, BodyDay? body, required LoadLevel load, required bool focusedToday, Set<Nudge> dismissed = const {}}) {
  final rules = <(Nudge, bool)>[
    (Nudge.napas, mood != null && mood <= 2),
    (Nudge.minum, now.hour >= 15 && (body?.water ?? 0) < 4),
    (Nudge.makanSiang, now.hour >= 13 && !(body?.meals[1] ?? false)),
    (Nudge.peregangan, load == LoadLevel.padat),
    (Nudge.jalan, now.hour >= 16 && (focusedToday || (body?.steps != null && body!.steps! < 3000))),
  ];
  for (final (n, ok) in rules) {
    if (ok && !dismissed.contains(n)) return n;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Langkah kaki (P1)
// ---------------------------------------------------------------------------

/// Pembacaan sensor penghitung langkah yang disimpan Beres. Sensornya memberi total sejak HP dinyalakan,
/// jadi langkah hari ini = pembacaan sekarang dikurangi [base] (pembacaan terakhir kemarin, atau saat mulai dihitung).
class StepLog {
  const StepLog({required this.baseDate, required this.base, required this.lastDate, required this.last});
  final DateTime baseDate, lastDate;
  final double base, last;

  Map<String, dynamic> toJson() => {'bd': _iso(baseDate), 'b': base, 'ld': _iso(lastDate), 'l': last};
  static StepLog fromJson(Map<String, dynamic> j) => StepLog(
    baseDate: DateTime.parse(j['bd'] as String),
    base: (j['b'] as num).toDouble(),
    lastDate: DateTime.parse(j['ld'] as String),
    last: (j['l'] as num).toDouble(),
  );
}

String _iso(DateTime d) => d.toIso8601String().substring(0, 10);

/// Catat [reading] untuk [today]; kembalikan log baru dan perkiraan langkah hari ini.
(StepLog, int) stepUpdate(StepLog? log, DateTime today, double reading) {
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  double base;
  if (log == null) {
    base = reading; // mulai dihitung sekarang
  } else if (log.baseDate != today) {
    // Hari baru. Kalau HP dinyalakan ulang sejak pembacaan terakhir, hitungannya mulai dari nol.
    base = reading < log.last ? 0 : (log.lastDate == yesterday ? log.last : reading);
  } else if (reading < log.last) {
    // Dinyalakan ulang hari ini: langkah yang sudah terhitung tetap dipertahankan.
    base = -(log.last - log.base);
  } else {
    base = log.base;
  }
  final steps = max(0, (reading - base).round());
  return (StepLog(baseDate: today, base: base, lastDate: today, last: reading), steps);
}
