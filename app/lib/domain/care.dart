import 'recurrence.dart';
import 'task.dart';

/// Pengingat badan yang dinyalakan user. Semua mati sampai user menyalakannya di Saya.
class CareSettings {
  const CareSettings({this.meals = false, this.water = false, this.sleep = false, this.sleepAt = 21 * 60 + 30});
  final bool meals, water, sleep;

  /// Jam pengingat tidur, menit sejak 00.00.
  final int sleepAt;

  bool get any => meals || water || sleep;

  CareSettings copyWith({bool? meals, bool? water, bool? sleep, int? sleepAt}) =>
      CareSettings(meals: meals ?? this.meals, water: water ?? this.water, sleep: sleep ?? this.sleep, sleepAt: sleepAt ?? this.sleepAt);

  Map<String, dynamic> toJson() => {'m': meals, 'w': water, 's': sleep, 'sa': sleepAt};
  static CareSettings fromJson(Map<String, dynamic> j) =>
      CareSettings(meals: j['m'] == true, water: j['w'] == true, sleep: j['s'] == true, sleepAt: (j['sa'] as num?)?.toInt() ?? 21 * 60 + 30);
}

/// Jam makan dan jam minum air (menit sejak 00.00).
const mealTimes = [(7 * 60, 'Sarapan dulu'), (12 * 60, 'Waktunya makan siang'), (19 * 60, 'Waktunya makan malam')];
const waterTimes = [8 * 60, 10 * 60, 14 * 60, 16 * 60, 18 * 60, 20 * 60];

/// Satu notifikasi yang dipasang di HP. [daily] memasang dirinya lagi untuk besok setiap kali muncul.
class Alarm {
  const Alarm({required this.id, required this.at, required this.title, required this.body, this.daily = false, this.channel = 'tasks'});
  final int id;
  final DateTime at;
  final String title, body;
  final bool daily;
  final String channel;

  Map<String, dynamic> toJson() => {'id': id, 'at': at.millisecondsSinceEpoch, 'title': title, 'body': body, 'daily': daily, 'channel': channel};
}

/// Kejadian berikutnya dari jam [minutes] setelah [now] (hari ini kalau belum lewat, kalau sudah besok).
DateTime nextAt(DateTime now, int minutes) {
  final t = DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
  return t.isAfter(now) ? t : DateTime(now.year, now.month, now.day + 1, minutes ~/ 60, minutes % 60);
}

List<Alarm> careAlarms(CareSettings s, DateTime now) => [
  if (s.meals)
    for (final (i, (m, title)) in mealTimes.indexed)
      Alarm(id: 1 + i, at: nextAt(now, m), title: title, body: 'Jeda sebentar, isi tenaga dulu.', daily: true, channel: 'care'),
  if (s.water)
    for (final (i, m) in waterTimes.indexed)
      Alarm(id: 10 + i, at: nextAt(now, m), title: 'Minum air dulu', body: 'Segelas air, lalu lanjut lagi.', daily: true, channel: 'care'),
  if (s.sleep)
    Alarm(
      id: 30,
      at: nextAt(now, s.sleepAt),
      title: 'Siap-siap tidur',
      body: 'Taruh HP dan redupkan lampu. Tidur cukup bikin besok lebih ringan.',
      daily: true,
      channel: 'care',
    ),
];

/// Tugas tanpa jam diingatkan pukul 08.00 di hari tenggatnya.
const taskDefaultMinutes = 8 * 60;

/// Pengingat tugas terbuka untuk 30 hari ke depan, paling banyak [limit], yang paling dekat dulu.
List<Alarm> taskAlarms(Iterable<Task> tasks, DateTime now, {String? Function(Task t)? listName, int limit = 60}) {
  final out = <(DateTime, Task, ReminderOffset)>[];
  final until = now.add(const Duration(days: 30));
  for (final t in tasks) {
    if (t.done || t.dueDate == null || t.reminders.isEmpty) continue;
    final d = t.dueDate!;
    final due = DateTime(d.year, d.month, d.day).add(Duration(minutes: t.dueMinutes ?? taskDefaultMinutes));
    for (final r in t.reminders) {
      final at = due.subtract(r.before);
      if (at.isAfter(now) && at.isBefore(until)) out.add((at, t, r));
    }
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (i, (at, t, r)) in out.take(limit).indexed) Alarm(id: 1000 + i, at: at, title: t.title, body: _taskBody(t, r, listName?.call(t)))];
}

String _taskBody(Task t, ReminderOffset r, String? list) {
  final jam = t.dueMinutes == null ? null : 'jam ${formatJam(t.dueMinutes!)}';
  final when = switch (r) {
    ReminderOffset.atDue => jam == null ? 'Hari ini' : 'Sekarang, $jam',
    ReminderOffset.day1 => jam == null ? 'Besok' : 'Besok $jam',
    _ => jam == null ? '${r.label} lagi' : '${r.label} lagi, $jam',
  };
  final steps = t.subtasks.where((s) => !s.done).map((s) => s.title).take(3).toList();
  return [when, if (list != null && list.isNotEmpty) list, if (steps.isNotEmpty) steps.join(', ')].join(' · ');
}
