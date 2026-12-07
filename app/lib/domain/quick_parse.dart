import 'recurrence.dart';
import 'task.dart';

/// Hasil membaca kalimat tambah-cepat, misalnya
/// "bayar listrik tiap tgl 20 jam 7 malam #rumah !" -> judul, tanggal, jam, ulangi, list, prioritas.
class QuickParse {
  QuickParse({
    required this.title,
    this.dueDate,
    this.minutes,
    this.repeat = const RepeatRule.none(),
    this.priority,
    this.listName,
    this.spans = const [],
    this.steps = const [],
    this.reminders = const {},
    this.notes = '',
  });
  final String title;

  /// Langkah dari kalimat ("antara lain cek A, cek B, dan cek C" -> tiga langkah).
  final List<String> steps;

  /// Pengingat dari kalimat ("ingetin aku 30 menit sebelumnya", "jangan lupa ...").
  final Set<ReminderOffset> reminders;

  /// Kalimat tambahan yang bukan judul dan bukan langkah; disimpan di catatan supaya tidak hilang.
  final String notes;

  /// Bagian kalimat asli yang dikenali (awal, akhir), untuk ditandai saat mengetik.
  final List<(int, int)> spans;
  final DateTime? dueDate;
  final int? minutes;
  final RepeatRule repeat;
  final Priority? priority;
  final String? listName;

  /// Ringkasan untuk ditampilkan saat mengetik, dalam urutan: tanggal, jam, ulangi, prioritas, list.
  List<String> chips(DateTime today) => [for (final (_, label) in chipItems(today)) label];

  /// Ringkasan dengan jenisnya: date, time, repeat, reminder, priority, steps, list.
  List<(String, String)> chipItems(DateTime today) => [
    if (dueDate != null) ('date', _dayLabel(dueDate!, today)),
    if (minutes != null) ('time', formatJam(minutes!)),
    if (repeat.repeats && repeat.isValid) ('repeat', repeat.describe()),
    if (reminders.isNotEmpty) ('reminder', reminders.length == 1 ? reminders.single.chipLabel : '${reminders.length} pengingat'),
    if (priority == Priority.high) ('priority', 'Penting'),
    if (priority == Priority.low) ('priority', 'Santai'),
    if (steps.isNotEmpty) ('steps', '${steps.length} langkah'),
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
  final reminders = <ReminderOffset>{};

  // Cocokkan pola, buang dari judul, jalankan aksi.
  bool take(String pattern, void Function(RegExpMatch m) f) {
    // Kata boleh diikuti tanda baca ("hari ini, lalu ..."), bukan hanya spasi.
    final m = RegExp(pattern.replaceAll(r'(?=\s)', r'(?=[\s.,;:!?)])'), caseSensitive: false).firstMatch(s);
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

  take(r'\s#([\w-]+)', (m) => list = m[1]) || take(r'\s(?:di|ke|masuk(?:in)?\s+ke|masukin)\s+list\s+([\w-]+)(?=\s)', (m) => list = m[1]);

  // Prioritas dari kata sehari-hari. "Nggak penting" dibaca sebelum "penting".
  if (take(r'\s(?:gak|ga|gk|nggak|ngga|enggak|tidak|tdk)\s+(?:penting|urgent|buru-buru|buru2|mendesak)(?=\s)', (_) {}) ||
      take(r'\s(?:santai(?:\s+aja)?|(?:kalau|kalo|klo)\s+sempat|kapan-kapan|kapan2|prioritas\s+rendah)(?=\s)', (_) {})) {
    priority = Priority.low;
  } else if (take(r'\s!+(?=\s)', (_) {}) ||
      take(r'\s\(?(?:penting(?:\s+banget)?|urgent|mendesak|segera|asap|prioritas\s+(?:tinggi|utama)|jadi\s+prioritas)\)?(?=\s)', (_) {})) {
    priority = Priority.high;
  } else if (take(r'\sprioritas\s+sedang(?=\s)', (_) {})) {
    priority = Priority.medium;
  }

  // Pengingat: "ingetin aku 30 menit sebelumnya", "sejam sebelumnya", "jangan lupa ...".
  const unit = r'(\d{1,3})\s*(menit|mnt|jam|hari)|(sejam|sehari|setengah\s+jam|semenit)';
  void remind(RegExpMatch m, int g) {
    if (m[g] == null && m[g + 2] == null) {
      reminders.add(ReminderOffset.atDue);
      return;
    }
    final before = switch ((m[g + 2] ?? '').toLowerCase().replaceAll(RegExp(r'\s+'), ' ')) {
      'sejam' => const Duration(hours: 1),
      'sehari' => const Duration(days: 1),
      'setengah jam' => const Duration(minutes: 30),
      'semenit' => const Duration(minutes: 1),
      _ => switch (m[g + 1]!.toLowerCase()) {
        'jam' => Duration(hours: int.parse(m[g]!)),
        'hari' => Duration(days: int.parse(m[g]!)),
        _ => Duration(minutes: int.parse(m[g]!)),
      },
    };
    reminders.add(_nearestReminder(before));
  }

  take(
    r'\s(?:tolong\s+)?(?:ingetin|ingatkan|ingatin|ingetkan|remind(?:er)?|alarm(?:in)?)(?:\s+(?:aku|saya|gue|gw|ya|dong|lagi))*(?:\s+(?:' +
        unit +
        r')(?:\s+sebelum(?:nya)?)?)?(?=\s)',
    (m) => remind(m, 1),
  );
  take(r'\s(?:' + unit + r')\s+sebelum(?:nya)?(?=\s)', (m) => remind(m, 1));
  take(r'\sjangan\s+(?:lupa|sampai\s+lupa)(?=\s)', (_) => reminders.add(ReminderOffset.atDue));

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

  // Bagian hari yang jelas: "besok pagi", "nanti malam", "sore ini". "Makan malam" tetap judul.
  take(r'\s(?:(nanti|ntar|besok|bsk|besuk|lusa)\s+(pagi|siang|sore|malam)|(pagi|siang|sore|malam)\s+ini)(?=\s)', (m) {
    final w = (m[1] ?? '').toLowerCase();
    due = today.add(Duration(days: w.startsWith('b') ? 1 : (w == 'lusa' ? 2 : 0)));
    minutes = _partOfDay[(m[2] ?? m[3])!.toLowerCase()];
  });

  // Tanggal
  take(r'\s(?:hari\s+ini|hr\s+ini|nanti|sekarang|skrg)(?=\s)', (_) => due ??= today) ||
      take(r'\s(?:besok|bsk|besuk)(?=\s)', (_) => due = today.add(const Duration(days: 1))) ||
      take(r'\s(\d{1,2})\s+hari\s+lagi(?=\s)', (m) => due = today.add(Duration(days: int.parse(m[1]!)))) ||
      take(r'\s(?:minggu|pekan)\s+depan(?=\s)', (_) => due = today.add(const Duration(days: 7))) ||
      take(r'\sbulan\s+depan(?=\s)', (_) => due = _day(today.year, today.month + 1, today.day)) ||
      take(r'\s(?:akhir\s+pekan|akhir\s+minggu|weekend|wiken)(?=\s)', (_) => due = today.add(Duration(days: (6 - today.weekday) % 7))) ||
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
  // "jam 8", "jam 8 teng", "pukul 7.30 malam", "jam setengah 8", "jam 8an", "14.30".
  void clock(RegExpMatch m) {
    final half = (m[1] ?? '').trim().isNotEmpty;
    var h = int.parse(m[2]!);
    var mm = int.parse(m[3] ?? '0');
    if (half) {
      h = (h + 23) % 24;
      mm = 30;
    }
    switch (m[4]?.toLowerCase()) {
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
  }

  const part = r'(?:\s+(pagi|siang|sore|malam))?(?:\s+(?:teng|tepat))?';
  take(r'\s(?:tepat\s+)?(?:jam|pukul|pkl\.?)\s*(setengah\s+)?(\d{1,2})(?:[.:](\d{2}))?(?:an)?' + part + r'(?=\s)', clock) ||
      take(r'\s(?:tepat\s+)?(setengah\s+)(\d{1,2})()' + part + r'(?=\s)', clock) ||
      take(r'\s(?:tepat\s+)?()(\d{1,2})[.:](\d{2})' + part + r'(?=\s)', clock);

  // Tanpa tanggal tapi berulang: mulai dari kejadian pertama mulai hari ini.
  if (due == null && repeat.repeats && repeat.isValid) due = repeat.nextAfter(today.subtract(const Duration(days: 1)));

  final (title, steps, notes) = _structure(s);
  return QuickParse(
    title: title,
    steps: steps,
    reminders: reminders,
    notes: notes,
    dueDate: due,
    minutes: minutes,
    repeat: repeat,
    priority: priority,
    listName: list,
    spans: spans..sort((x, y) => x.$1.compareTo(y.$1)),
  );
}

const _partOfDay = {'pagi': 8 * 60, 'siang': 12 * 60, 'sore': 16 * 60, 'malam': 19 * 60};

/// Pengingat terdekat yang tersedia (10 menit, 30 menit, 1 jam, 1 hari sebelum).
ReminderOffset _nearestReminder(Duration before) {
  if (before == Duration.zero) return ReminderOffset.atDue;
  final options = ReminderOffset.values.where((o) => o != ReminderOffset.atDue);
  return options.reduce((a, b) => (a.before - before).abs() <= (b.before - before).abs() ? a : b);
}

/// Penanda daftar: "antara lain", "yaitu", "di antaranya", "meliputi", "isinya", "list:".
final _listMarker = RegExp(
  r'\b(?:antara\s+lain|diantaranya|di\s+antaranya|yaitu|yakni|meliputi|terdiri\s+(?:dari|atas)|isinya|list(?:nya)?\s*:|daftar(?:nya)?\s*:|langkah(?:nya)?\s*:)\s*:?',
  caseSensitive: false,
);

/// Kalimat pengantar yang bukan tugas: "ada beberapa list yg harus aku lakuin".
final _metaSentence = RegExp(
  r'\b(?:list|daftar|hal|hal2|tugas|kerjaan|kegiatan|agenda|to-?do|beberapa|bbrp|yg\s+harus|yang\s+harus|lakuin|lakukan|kerjain|kerjakan|dikerjakan|dilakuin)\b',
  caseSensitive: false,
);

/// Pemisah antar langkah: koma, titik koma, baris baru, "+", atau kata sambung.
final _itemSep = RegExp(r'\s*(?:[,;\n]|\s\+\s)\s*|\s+(?:dan|lalu|terus|trus|serta|sama|abis\s+itu|habis\s+itu)\s+', caseSensitive: false);

String _cap(String x) => x.isEmpty ? x : x[0].toUpperCase() + x.substring(1);

/// Rapikan potongan kalimat: tanpa penomoran/bullet di depan, kata sambung di depan, dan tanda baca di belakang.
String _clean(String x) => x
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .trim()
    .replaceFirst(RegExp(r'^(?:[-*•·]|\d{1,2}[.)])\s*'), '')
    .replaceFirst(RegExp(r'^(?:dan|lalu|terus|trus|serta|sama|juga)\s+', caseSensitive: false), '')
    .replaceFirst(RegExp(r'[\s.,;:!?]+$'), '')
    .trim();

List<String> _items(String tail) => [for (final p in tail.split(_itemSep)) _clean(p)].where((p) => p.isNotEmpty).map(_cap).toList();

/// Pisahkan sisa kalimat jadi judul, langkah, dan catatan.
/// "Masuk kerja. Ada beberapa list yg harus aku lakuin, antara lain cek meta ads, cek konten, dan cek jadwal"
/// -> "Masuk kerja" + tiga langkah. Kalimat biasa tanpa penanda daftar tetap jadi judul utuh.
(String, List<String>, String) _structure(String raw) {
  final text = raw.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  String head = text, tail = '';
  var marker = _listMarker.firstMatch(text);
  if (marker != null) {
    head = text.substring(0, marker.start);
    tail = text.substring(marker.end);
  } else {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final colon = RegExp(r':\s').firstMatch(text);
    if (lines.length > 1) {
      // Beberapa baris: baris pertama judul, sisanya langkah.
      head = lines.first;
      tail = lines.skip(1).join('\n');
    } else if (colon != null && _items(text.substring(colon.end)).length >= 2) {
      head = text.substring(0, colon.start);
      tail = text.substring(colon.end);
    } else {
      // Kalimat kedua dst. yang berupa daftar ("cek A, cek B, dan cek C") jadi langkah.
      final sentences = text.split(RegExp(r'(?<=[.!?])\s+'));
      for (var i = 1; i < sentences.length; i++) {
        if (sentences[i].contains(',') && _items(sentences[i]).length >= 2) {
          head = sentences.take(i).join(' ');
          tail = sentences.skip(i).join(', ');
          break;
        }
      }
    }
  }
  final steps = tail.isEmpty ? <String>[] : _items(tail);
  // Judul: kalimat pertama. Kalimat pengantar dibuang, kalimat lain masuk catatan.
  final parts = head.split(RegExp(r'(?<=[.!?])\s+|\s*,\s*(?=(?:ada|aku|saya|gue|gw)\b)', caseSensitive: false)).map(_clean).where((x) => x.isNotEmpty).toList();
  var title = parts.isEmpty ? '' : parts.first;
  final notes = steps.isEmpty ? '' : parts.skip(1).where((x) => !_metaSentence.hasMatch(x)).map(_cap).join('. ');
  // Tanpa daftar: seluruh kalimat tetap judul, cukup dirapikan (spasi sisa kata yang terbaca, tanda baca di ujung).
  if (steps.isEmpty) title = _clean(text.replaceAll('\n', ' ')).replaceAll(RegExp(r'\s+([,.;:!?])'), r'$1').replaceAll(RegExp(r'[,;]+$'), '');
  // "Masuk kerja teng" (teng = tepat waktu) tanpa jam: kata itu bukan bagian judul.
  title = title.replaceFirst(RegExp(r'\s+(?:teng|tepat)$', caseSensitive: false), '');
  if (title.isEmpty && steps.isNotEmpty) title = steps.removeAt(0);
  return (_cap(title), steps, notes);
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
