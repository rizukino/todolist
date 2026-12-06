import 'recurrence.dart';

/// Hari beruntun yang tidak menghukum: hari dihitung aktif kalau ada tugas beres atau sesi fokus,
/// dan setiap pekan (Senin sampai Minggu) boleh bolong satu hari tanpa memutus rentetan ("hari libur").
class Streak {
  const Streak({required this.count, required this.restDays, required this.activeToday, required this.restLeftThisWeek});
  const Streak.none() : count = 0, restDays = const {}, activeToday = false, restLeftThisWeek = true;

  /// Jumlah hari aktif dalam rentetan (hari libur tidak ikut dihitung).
  final int count;

  /// Hari libur yang terpakai di dalam rentetan.
  final Set<DateTime> restDays;

  /// Sudah ada yang beres hari ini. Kalau belum, rentetan tetap utuh sampai hari berganti.
  final bool activeToday;

  /// Hari libur pekan ini belum terpakai.
  final bool restLeftThisWeek;
}

DateTime _monday(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));

/// [active] = tanggal-tanggal (tanpa jam) yang ada kegiatannya.
Streak computeStreak(DateTime today, Set<DateTime> active) {
  today = dateOnly(today);
  if (active.isEmpty) return const Streak.none();
  final first = active.reduce((a, b) => a.isBefore(b) ? a : b);
  final activeToday = active.contains(today);
  var d = activeToday ? today : today.subtract(const Duration(days: 1));
  var count = 0;
  final usedWeeks = <DateTime>{};
  final rest = <DateTime>[];
  DateTime? oldestActive;
  while (!d.isBefore(first)) {
    if (active.contains(d)) {
      count++;
      oldestActive = d;
    } else {
      final w = _monday(d);
      if (usedWeeks.contains(w)) break;
      usedWeeks.add(w);
      rest.add(d);
    }
    d = DateTime(d.year, d.month, d.day - 1);
  }
  // Hari libur yang lebih tua dari hari aktif terakhir tidak menjembatani apa pun.
  final restDays = {
    for (final r in rest)
      if (oldestActive != null && r.isAfter(oldestActive)) r,
  };
  final thisWeek = _monday(today);
  final restLeft = !restDays.any((r) => _monday(r) == thisWeek);
  return Streak(count: count, restDays: restDays, activeToday: activeToday, restLeftThisWeek: restLeft);
}
