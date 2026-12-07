import 'recurrence.dart';

/// Kebiasaan harian dengan catatan hari-hari yang sudah dilakukan.
class Habit {
  Habit({required this.id, required this.name, this.icon = 0, Set<DateTime>? done, String? auto}) : done = done ?? {}, auto = auto ?? habitAutoFor(name);
  final String id;
  String name;
  int icon; // indeks ke habitIcons di UI

  /// Hari yang dicentang sendiri.
  final Set<DateTime> done;

  /// Ukuran dari catatan Badan yang mencentang kebiasaan ini sendiri ('water8', 'steps5k', 'sleep7'), atau null.
  final String? auto;

  /// Hari yang tercentang dari catatan Badan (dihitung ulang oleh store, tidak disimpan).
  Set<DateTime> autoDone = {};

  bool doneOn(DateTime day) => done.contains(dateOnly(day)) || autoDone.contains(dateOnly(day));
  bool autoOn(DateTime day) => autoDone.contains(dateOnly(day));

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
    final days = {...done, ...autoDone}.toList()..sort();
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
    'auto': ?auto,
    'done': [for (final d in done) d.toIso8601String().substring(0, 10)],
  };
  static Habit fromJson(Map<String, dynamic> m) => Habit(
    id: m['id'] as String,
    name: m['name'] as String,
    icon: (m['icon'] as num?)?.toInt() ?? 0,
    auto: m['auto'] as String?,
    done: {
      for (final s in (m['done'] as List? ?? const []))
        if (s is String && DateTime.tryParse(s) != null) DateTime.parse(s),
    },
  );
}

/// Kebiasaan yang bisa tercentang sendiri dari catatan Badan.
const habitAutos = <String, ({String name, int icon, String why})>{
  'water8': (name: 'Minum 8 gelas air', icon: 0, why: '8 gelas air'),
  'steps5k': (name: 'Jalan 5.000 langkah', icon: 5, why: '5.000 langkah'),
  'sleep7': (name: 'Tidur 7 jam', icon: 3, why: 'tidur 7 jam'),
};

/// "Minum 8 gelas air" -> 'water8'. Nama lain tidak otomatis.
String? habitAutoFor(String name) {
  final n = name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (RegExp(r'minum.*\b8 gelas').hasMatch(n)) return 'water8';
  if (RegExp(r'jalan.*\b5[.]?000 langkah').hasMatch(n)) return 'steps5k';
  if (RegExp(r'tidur.*\b7 jam').hasMatch(n)) return 'sleep7';
  return null;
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
