import 'recurrence.dart';
import 'task.dart';

/// Hasil membaca kalimat tambah-cepat, misalnya
/// "bayar listrik tiap tgl 20 jam 7 malam #rumah !" -> judul, tanggal, jam, ulangi, list, prioritas.
class QuickParse {
  QuickParse({required this.title, this.dueDate, this.minutes, this.repeat = const RepeatRule.none(), this.priority, this.listName, this.spans = const []});
  final String title;

  /// Bagian kalimat asli yang dikenali (awal, akhir), untuk ditandai saat mengetik.
  final List<(int, int)> spans;
  final DateTime? dueDate;
  final int? minutes;
  final RepeatRule repeat;
  final Priority? priority;
  final String? listName;

  /// Ringkasan untuk ditampilkan saat mengetik, dalam urutan: tanggal, jam, ulangi, prioritas, list.
  List<String> chips(DateTime today) => [
    if (dueDate != null) _dayLabel(dueDate!, today),
    if (minutes != null) formatJam(minutes!),
    if (repeat.repeats && repeat.isValid) repeat.describe(),
    if (priority == Priority.high) 'Penting',
    if (listName != null) '#$listName',
  ];

  /// Seperti [chips], dengan jenisnya: date, time, repeat, priority, list.
  List<(String, String)> chipItems(DateTime today) => [
    if (dueDate != null) ('date', _dayLabel(dueDate!, today)),
    if (minutes != null) ('time', formatJam(minutes!)),
    if (repeat.repeats && repeat.isValid) ('repeat', repeat.describe()),
    if (priority == Priority.high) ('priority', 'Penting'),
    if (listName != null) ('list', '#$listName'),
  ];

  static String _dayLabel(DateTime d, DateTime today) {
    final diff = dateOnly(d).difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff == 2) return 'Lusa';
    return '${hariNama[d.weekday - 1]}, ${d.day} ${bulanNama[d.month - 1]}';
  }
}

const _hari = {'senin': 1, 'selasa': 2, 'rabu': 3, 'kamis': 4, 'jumat': 5, "jum'at": 5, 'sabtu': 6, 'minggu': 7, 'ahad': 7};
const _bulan = {
  'jan': 1,
  'januari': 1,
  'feb': 2,
  'februari': 2,
  'mar': 3,
  'maret': 3,
  'apr': 4,
  'april': 4,
  'mei': 5,
  'jun': 6,
  'juni': 6,
  'jul': 7,
  'juli': 7,
  'agu': 8,
  'agt': 8,
  'agustus': 8,
  'sep': 9,
  'september': 9,
  'okt': 10,
  'oktober': 10,
  'nov': 11,
  'november': 11,
  'des': 12,
  'desember': 12,
};
final _hariRe = _hari.keys.map(RegExp.escape).join('|');
final _bulanRe = (_bulan.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).map(RegExp.escape).join('|');

QuickParse parseQuick(String input, DateTime now) {
  final today = dateOnly(now);
  final lead = input.length - input.trimLeft().length;
  var s = ' ${input.trim()} ';
  final spans = <(int, int)>[];
  DateTime? due;
  int? minutes;
  var repeat = const RepeatRule.none();
  Priority? priority;
  String? list;

  // Cocokkan pola, buang dari judul, jalankan aksi.
  bool take(String pattern, void Function(RegExpMatch m) f) {
    final m = RegExp(pattern, caseSensitive: false).firstMatch(s);
    if (m == null) return false;
    f(m);
    // Ganti dengan spasi sepanjang yang dibuang, supaya posisi tetap sejajar dengan kalimat asli.
    var a = m.start, b = m.end;
    while (a < b && s[a].trim().isEmpty) {
      a++;
    }
    while (b > a && s[b - 1].trim().isEmpty) {
      b--;
    }
    if (b > a) spans.add((a - 1 + lead, b - 1 + lead));
    s = s.replaceRange(m.start, m.end, ' ' * (m.end - m.start));
    return true;
  }

  take(r'\s#([\w-]+)', (m) => list = m[1]);
  if (take(r'\s!+(?=\s)', (_) {}) || take(r'\s\(?penting\)?(?=\s)', (_) {})) priority = Priority.high;

  // Ulangi
  take(r'\s(?:tiap|setiap)\s+hari\s+kerja(?=\s)', (_) => repeat = RepeatRule.weekly({1, 2, 3, 4, 5})) ||
      take(r'\s(?:tiap|setiap)\s+(\d{1,3})\s+hari(?=\s)', (m) => repeat = RepeatRule.daily(int.parse(m[1]!))) ||
      take(r'\s(?:tiap|setiap)\s+(?:hari\s+)?((?:' + _hariRe + r')(?:\s*(?:,|dan)\s*(?:' + _hariRe + r'))*)(?=\s)', (m) {
        repeat = RepeatRule.weekly({for (final w in RegExp(_hariRe, caseSensitive: false).allMatches(m[1]!)) _hari[w[0]!.toLowerCase()]!});
      }) ||
      take(r'\s(?:tiap|setiap)\s+hari(?=\s)', (_) => repeat = RepeatRule.daily(1)) ||
      take(r'\s(?:tiap|setiap)\s+minggu(?=\s)', (_) => repeat = RepeatRule.weekly({today.weekday})) ||
      take(r'\s(?:tiap|setiap)\s+(?:bulan\s+)?(?:tgl|tanggal)\s+(\d{1,2})(?:\s*(?:,|dan)\s*(\d{1,2}))?(?=\s)', (m) {
        repeat = RepeatRule.monthly({int.parse(m[1]!), if (m[2] != null) int.parse(m[2]!)}.where((d) => d >= 1 && d <= 31).toSet());
      }) ||
      take(r'\s(?:tiap|setiap)\s+bulan(?=\s)', (_) => repeat = RepeatRule.monthly({today.day}));

  // Tanggal
  take(r'\s(?:hari\s+ini|nanti)(?=\s)', (_) => due = today) ||
      take(r'\sbesok(?=\s)', (_) => due = today.add(const Duration(days: 1))) ||
      take(r'\slusa(?=\s)', (_) => due = today.add(const Duration(days: 2))) ||
      take(r'\s(?:tgl|tanggal)?\s*(\d{1,2})\s+(' + _bulanRe + r')(?:\s+(\d{4}))?(?=\s)', (m) {
        final d = int.parse(m[1]!), mo = _bulan[m[2]!.toLowerCase()]!;
        var y = m[3] != null ? int.parse(m[3]!) : today.year;
        if (m[3] == null && _day(y, mo, d).isBefore(today)) y++;
        due = _day(y, mo, d);
      }) ||
      take(r'\s(?:tgl|tanggal)\s+(\d{1,2})(?=\s)', (m) {
        final d = int.parse(m[1]!);
        var x = _day(today.year, today.month, d);
        if (x.isBefore(today)) x = _day(today.year, today.month + 1, d);
        due = x;
      }) ||
      // "minggu" polos berarti pekan ("minggu ini", "minggu depan"); hari Minggu ditulis "hari minggu" atau "ahad".
      take(r'\s(?:hari\s+(' + _hariRe + r')|(?!minggu\s)(' + _hariRe + r'))(\s+depan)?(?=\s)', (m) {
        final w = _hari[(m[1] ?? m[2])!.toLowerCase()]!;
        var add = (w - today.weekday) % 7;
        if (add == 0) add = 7;
        due = today.add(Duration(days: add));
      });

  // Jam
  take(r'\s(?:jam|pukul|pkl\.?)\s*(\d{1,2})(?:[.:](\d{2}))?(?:\s+(pagi|siang|sore|malam))?(?=\s)', (m) {
    var h = int.parse(m[1]!);
    final mm = int.parse(m[2] ?? '0');
    switch (m[3]?.toLowerCase()) {
      case 'pagi':
        if (h == 12) h = 0;
      case 'siang':
        if (h < 6) h += 12;
      case 'sore':
        if (h < 12) h += 12;
      case 'malam':
        if (h == 12) {
          h = 0;
        } else if (h >= 6 && h < 12) {
          h += 12;
        }
    }
    if (h < 24 && mm < 60) minutes = h * 60 + mm;
  });

  // Tanpa tanggal tapi berulang: mulai dari kejadian pertama mulai hari ini.
  if (due == null && repeat.repeats && repeat.isValid) due = repeat.nextAfter(today.subtract(const Duration(days: 1)));

  var title = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (title.isNotEmpty) title = title[0].toUpperCase() + title.substring(1);
  return QuickParse(
    title: title,
    dueDate: due,
    minutes: minutes,
    repeat: repeat,
    priority: priority,
    listName: list,
    spans: spans..sort((x, y) => x.$1.compareTo(y.$1)),
  );
}

/// Tanggal tanpa meluber ke bulan berikutnya: tgl 31 di bulan 30 hari = tanggal 30.
DateTime _day(int y, int m, int d) {
  final last = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d > last ? last : d);
}

const _maxRupiah = 999999999999;

/// "28rb", "28k", "Rp28.000", "28.000" di akhir nama barang -> harga dalam rupiah.
(String, int?) splitPrice(String text) {
  final trimmed = text.trim();
  final m = RegExp(r'\s+(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d+)\s*(rb|ribu|k|jt|juta)?$', caseSensitive: false).firstMatch(trimmed);
  if (m == null) return (trimmed, null);
  final rawDigits = m[1]!.replaceAll(RegExp(r'[.,]'), '');
  if (rawDigits.length > 12) return (trimmed, null);
  final digits = int.tryParse(rawDigits);
  if (digits == null || digits <= 0) return (trimmed, null);
  final unit = m[2]?.toLowerCase();
  final mult = switch (unit) {
    'rb' || 'ribu' || 'k' => 1000,
    'jt' || 'juta' => 1000000,
    _ => 1,
  };
  if (digits > _maxRupiah ~/ mult) return (trimmed, null);
  final v = digits * mult;
  final hasRp = m[0]!.toLowerCase().contains('rp');
  // Angka polos kecil tanpa "rp" atau satuan (mis. "Telur 2") bukan harga.
  if (unit == null && !hasRp && !m[1]!.contains(RegExp(r'[.,]')) && v < 1000) return (trimmed, null);
  final name = trimmed.substring(0, m.start).trim();
  if (name.isEmpty) return (trimmed, null);
  return (name, v);
}

/// 284000 -> "Rp 284.000"
String rupiah(int v) {
  final s = v.abs().toString(), out = StringBuffer(v < 0 ? '-Rp ' : 'Rp ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}
