import 'recurrence.dart';

/// Kebiasaan harian dengan catatan hari-hari yang sudah dilakukan.
class Habit {
  Habit({required this.id, required this.name, this.icon = 0, Set<DateTime>? done}) : done = done ?? {};
  final String id;
  String name;
  int icon; // indeks ke habitIcons di UI
  final Set<DateTime> done;

  bool doneOn(DateTime day) => done.contains(dateOnly(day));

  /// Hari berturut-turut sampai hari ini (atau kemarin, kalau hari ini belum).
  int streak(DateTime today) {
    var d = dateOnly(today);
    if (!doneOn(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (doneOn(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  int bestStreak() {
    final days = done.toList()..sort();
    var best = 0, cur = 0;
    DateTime? prev;
    for (final d in days) {
      cur = prev != null && d.difference(prev).inDays == 1 ? cur + 1 : 1;
      if (cur > best) best = cur;
      prev = d;
    }
    return best;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'done': [for (final d in done) d.toIso8601String().substring(0, 10)],
  };
  static Habit fromJson(Map<String, dynamic> m) => Habit(
    id: m['id'] as String,
    name: m['name'] as String,
    icon: (m['icon'] as num?)?.toInt() ?? 0,
    done: {
      for (final s in (m['done'] as List? ?? const []))
        if (s is String && DateTime.tryParse(s) != null) DateTime.parse(s),
    },
  );
}

/// Satu sesi fokus (Pomodoro) yang selesai.
class FocusSession {
  FocusSession({required this.end, required this.minutes, this.taskTitle});
  final DateTime end;
  final int minutes;
  final String? taskTitle;

  Map<String, dynamic> toJson() => {'end': end.toIso8601String(), 'min': minutes, 'task': taskTitle};
  static FocusSession fromJson(Map<String, dynamic> m) =>
      FocusSession(end: DateTime.parse(m['end'] as String), minutes: (m['min'] as num).toInt(), taskTitle: m['task'] as String?);
}
