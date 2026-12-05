/// Aturan pengulangan task dan teks bahasa Indonesianya.
library;

const hariNama = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const bulanNama = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _rruleDay = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// Tanggal tanpa jam (jam 00.00 waktu lokal).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Senin, 7 Desember 2026"
String formatTanggal(DateTime d) =>
    '${hariNama[d.weekday - 1]}, ${d.day} ${bulanNama[d.month - 1]} ${d.year}';

/// "10.00"
String formatJam(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';

/// Menggabungkan daftar dengan gaya PUEBI: "a", "a dan b", "a, b, dan c".
String gabung(List<String> items) {
  if (items.length < 2) return items.join();
  if (items.length == 2) return '${items[0]} dan ${items[1]}';
  return '${items.sublist(0, items.length - 1).join(', ')}, dan ${items.last}';
}

enum RepeatFreq { none, daily, weekly, monthly }

class RepeatRule {
  const RepeatRule._(this.freq, this.interval, this.weekdays, this.monthDays);

  const RepeatRule.none() : this._(RepeatFreq.none, 1, const {}, const {});
  RepeatRule.daily([int every = 1]) : this._(RepeatFreq.daily, every.clamp(1, 365), const {}, const {});
  RepeatRule.weekly(Set<int> days) : this._(RepeatFreq.weekly, 1, Set.unmodifiable(days), const {});
  RepeatRule.monthly(Set<int> dates) : this._(RepeatFreq.monthly, 1, const {}, Set.unmodifiable(dates));

  final RepeatFreq freq;

  /// Untuk harian: tiap N hari.
  final int interval;

  /// Untuk mingguan: [DateTime.monday] (1) sampai [DateTime.sunday] (7).
  final Set<int> weekdays;

  /// Untuk bulanan: tanggal 1–31.
  final Set<int> monthDays;

  bool get repeats => freq != RepeatFreq.none;

  bool get isValid => switch (freq) {
        RepeatFreq.weekly => weekdays.isNotEmpty,
        RepeatFreq.monthly => monthDays.isNotEmpty,
        _ => true,
      };

  /// Ada tanggal > 28 yang akan dilewati di bulan yang lebih pendek.
  bool get skipsShortMonths => freq == RepeatFreq.monthly && monthDays.any((d) => d > 28);

  /// Kejadian berikutnya setelah [from] (tanggal saja). Null kalau tidak berulang.
  DateTime? nextAfter(DateTime from) {
    if (!repeats || !isValid) return null;
    final start = dateOnly(from);
    if (freq == RepeatFreq.daily) return DateTime(start.year, start.month, start.day + interval);
    for (var i = 1; i <= 400; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      if (freq == RepeatFreq.weekly && weekdays.contains(d.weekday)) return d;
      if (freq == RepeatFreq.monthly && monthDays.contains(d.day)) return d;
    }
    return null;
  }

  /// Ringkasan satu kalimat, mis. "Tiap Senin, Kamis, dan Jumat".
  String describe() {
    switch (freq) {
      case RepeatFreq.none:
        return 'Tidak berulang';
      case RepeatFreq.daily:
        return interval == 1 ? 'Tiap hari' : 'Tiap $interval hari';
      case RepeatFreq.weekly:
        if (weekdays.isEmpty) return 'Pilih minimal satu hari';
        if (weekdays.length == 7) return 'Tiap hari';
        if (weekdays.length == 5 && weekdays.every((d) => d <= 5)) return 'Tiap hari kerja';
        final sorted = weekdays.toList()..sort();
        return 'Tiap ${gabung([for (final d in sorted) hariNama[d - 1]])}';
      case RepeatFreq.monthly:
        if (monthDays.isEmpty) return 'Pilih minimal satu tanggal';
        final sorted = monthDays.toList()..sort();
        return 'Tiap bulan tanggal ${gabung([for (final d in sorted) '$d'])}';
    }
  }

  /// Format RRULE (RFC 5545) untuk disimpan di database.
  String? toRRule() => switch (freq) {
        RepeatFreq.none => null,
        RepeatFreq.daily => 'FREQ=DAILY;INTERVAL=$interval',
        RepeatFreq.weekly => 'FREQ=WEEKLY;BYDAY=${(weekdays.toList()..sort()).map((d) => _rruleDay[d - 1]).join(',')}',
        RepeatFreq.monthly => 'FREQ=MONTHLY;BYMONTHDAY=${(monthDays.toList()..sort()).join(',')}',
      };

  static RepeatRule fromRRule(String? rule) {
    if (rule == null || rule.isEmpty) return const RepeatRule.none();
    final parts = {
      for (final p in rule.split(';'))
        if (p.contains('=')) p.split('=')[0].toUpperCase(): p.split('=')[1],
    };
    switch (parts['FREQ']?.toUpperCase()) {
      case 'DAILY':
        return RepeatRule.daily(int.tryParse(parts['INTERVAL'] ?? '1') ?? 1);
      case 'WEEKLY':
        return RepeatRule.weekly({
          for (final d in (parts['BYDAY'] ?? '').split(','))
            if (_rruleDay.contains(d.toUpperCase())) _rruleDay.indexOf(d.toUpperCase()) + 1,
        });
      case 'MONTHLY':
        return RepeatRule.monthly({
          for (final d in (parts['BYMONTHDAY'] ?? '').split(','))
            if ((int.tryParse(d) ?? 0) case final n when n >= 1 && n <= 31) n,
        });
      default:
        return const RepeatRule.none();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is RepeatRule && other.toRRule() == toRRule() && other.freq == freq;

  @override
  int get hashCode => Object.hash(freq, toRRule());
}

/// Kapan pengingat berbunyi, relatif terhadap tenggat.
enum ReminderOffset {
  atDue(Duration.zero, 'Saat tenggat'),
  min10(Duration(minutes: 10), '10 menit'),
  min30(Duration(minutes: 30), '30 menit'),
  hour1(Duration(hours: 1), '1 jam'),
  day1(Duration(days: 1), '1 hari');

  const ReminderOffset(this.before, this.label);
  final Duration before;
  final String label;

  String get chipLabel => this == atDue ? label : '$label sebelum';
}

/// "30 menit sebelumnya", "saat tenggat dan 1 jam sebelumnya", atau "Tanpa pengingat".
String describeReminders(Set<ReminderOffset> r, {bool capital = false}) {
  if (r.isEmpty) return 'Tanpa pengingat';
  final before = [for (final o in ReminderOffset.values) if (o != ReminderOffset.atDue && r.contains(o)) o.label];
  final s = before.isEmpty
      ? 'saat tenggat'
      : '${gabung([if (r.contains(ReminderOffset.atDue)) 'saat tenggat', ...before])} sebelumnya';
  return capital ? s[0].toUpperCase() + s.substring(1) : s;
}
