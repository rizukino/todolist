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
    if (steps.isNotEmpty) ('steps', '${steps.length} detail'),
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

  // "pas di pagi harinya", "siangnya": bagian hari tanpa mengubah tanggal.
  if (minutes == null) {
    take(r'\s(?:(?:pas|di|pada|waktu)\s+)*(pagi|siang|sore|malam)\s*(?:hari\s*nya|harinya|nya)(?=\s)', (m) => minutes = _partOfDay[m[1]!.toLowerCase()]);
  }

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
      // Tanpa pagi/siang/sore/malam: jam 1-5 hampir selalu sore ("jam 5 pulang kantor").
      case null when h >= 1 && h <= 5:
        h += 12;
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
final _itemSep = RegExp(r'\s*(?:[,;\n]|\s\+\s)\s*|\s+(?:dan|lalu|terus|trus|serta|abis\s+itu|habis\s+itu|setelah\s+itu)\s+', caseSensitive: false);

String _cap(String x) => x.isEmpty ? x : x[0].toUpperCase() + x.substring(1);

/// Rapikan potongan kalimat: tanpa penomoran/bullet di depan, kata sambung di depan, dan tanda baca di belakang.
String _clean(String x) => x
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .trim()
    .replaceFirst(RegExp(r'^[\s,.;:!?]+'), '')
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

// ======================================================================
// Memahami kalimat: satu ketikan bisa jadi beberapa tugas
// ======================================================================

/// Satu tugas hasil membaca kalimat.
class TaskDraft {
  TaskDraft({
    required this.title,
    this.steps = const [],
    this.dueDate,
    this.minutes,
    this.reminders = const {},
    this.priority,
    this.repeat = const RepeatRule.none(),
    this.listName,
    this.notes = '',
  });
  final String title;
  final List<String> steps;
  final DateTime? dueDate;
  final int? minutes;
  final Set<ReminderOffset> reminders;
  final Priority? priority;
  final RepeatRule repeat;

  /// Nama list yang ditebak (null = Inbox).
  final String? listName;
  final String notes;

  TaskDraft copyWith({String? title, DateTime? dueDate, int? minutes, bool clearMinutes = false, String? listName, String? notes}) => TaskDraft(
    title: title ?? this.title,
    steps: steps,
    dueDate: dueDate ?? this.dueDate,
    minutes: clearMinutes ? null : (minutes ?? this.minutes),
    reminders: reminders,
    priority: priority,
    repeat: repeat,
    listName: listName ?? this.listName,
    notes: notes ?? this.notes,
  );

  /// Ringkasan untuk pratinjau saat mengetik, sama seperti [QuickParse.chipItems].
  List<(String, String)> chipItems(DateTime today) => QuickParse(
    title: title,
    dueDate: dueDate,
    minutes: minutes,
    repeat: repeat,
    priority: priority,
    listName: listName,
    steps: steps,
    reminders: reminders,
  ).chipItems(today);
}

/// Kata kerja yang sering membuka tugas. Dipakai untuk meneruskan kata kerja ke barang berikutnya
/// ("cek A, B, C" -> cek A, cek B, cek C) dan untuk judul ringkas.
const _verbs = {
  'cek',
  'kirim',
  'telpon',
  'hubungi',
  'kontak',
  'chat',
  'balas',
  'bales',
  'email',
  'beli',
  'belanja',
  'bayar',
  'ambil',
  'antar',
  'anter',
  'anterin',
  'antarin',
  'temenin',
  'jemput',
  'jemputin',
  'bikin',
  'buat',
  'tulis',
  'edit',
  'upload',
  'posting',
  'post',
  'review',
  'revisi',
  'rapat',
  'meeting',
  'benerin',
  'perbaiki',
  'servis',
  'siapkan',
  'siapin',
  'beresin',
  'cuci',
  'masak',
  'setrika',
  'bersihin',
  'urus',
  'cari',
  'print',
  'cetak',
  'scan',
  'transfer',
  'setor',
  'lapor',
  'bahas',
  'diskusi',
  'presentasi',
  'jadwalin',
  'atur',
  'pesan',
  'order',
  'booking',
  'daftar',
  'isi',
  'tanya',
  'minta',
  'konfirmasi',
  'follow',
  'followup',
  'shooting',
  'foto',
  'rekam',
  'latihan',
  'olahraga',
  'lari',
  'belajar',
  'baca',
  'nonton',
  'tidur',
  'minum',
  'makan',
  'mandi',
  'jalan',
  'pulang',
  'berangkat',
  'ke',
  'temui',
  'ketemu',
  'cicil',
  'masuk',
  'laundry',
  'londri',
  'jemur',
  'kontrol',
  'periksa',
  'potong',
  'tukar',
  'tarik',
  'nabung',
  'ganti',
  'pasang',
  'balikin',
  'pinjam',
  'pinjem',
};

/// Kata yang tidak dipakai untuk menebak topik judul.
const _stop = {
  'yang',
  'untuk',
  'buat',
  'di',
  'ke',
  'dari',
  'dan',
  'atau',
  'dengan',
  'ini',
  'itu',
  'aku',
  'saya',
  'kamu',
  'nya',
  'juga',
  'lagi',
  'sama',
  'ada',
  'mau',
  'akan',
  'harus',
  'perlu',
  'udah',
  'sudah',
  'belum',
  'aja',
  'saja',
  'para',
  'semua',
  'beberapa',
  'hari',
  'besok',
  'nanti',
};

/// Bahasa chat -> baku secukupnya, supaya aturan baca lain berlaku ("ntr mau ngecek ... sebelom jam 5").
String normalizeChat(String input) {
  const words = {
    'yg': 'yang',
    'dgn': 'dengan',
    'utk': 'untuk',
    'krn': 'karena',
    'tlg': 'tolong',
    'jgn': 'jangan',
    'sblm': 'sebelum',
    'sebelom': 'sebelum',
    'sblum': 'sebelum',
    'ngecek': 'cek',
    'ngecheck': 'cek',
    'ngechek': 'cek',
    'check': 'cek',
    'ngedit': 'edit',
    'ngirim': 'kirim',
    'nelpon': 'telpon',
    'nelfon': 'telpon',
    'telfon': 'telpon',
    'nyari': 'cari',
    'ngurus': 'urus',
    'ntar': 'nanti',
    'ntr': 'nanti',
    'nnti': 'nanti',
    'entar': 'nanti',
    'mo': 'mau',
    'pengen': 'mau',
    'ama': 'sama',
    'ngebales': 'bales',
    'ngepost': 'posting',
    'ngupload': 'upload',
    'nyiapin': 'siapin',
    'ngebenerin': 'benerin',
    'ngejemput': 'jemput',
    'nganter': 'anter',
    'nganterin': 'anterin',
    'nemenin': 'temenin',
    'nemanin': 'temenin',
    'besokannya': 'besoknya',
    'esoknya': 'besoknya',
  };
  var s = input.replaceAllMapped(RegExp(r'[A-Za-z]+'), (m) => words[m[0]!.toLowerCase()] ?? m[0]!);
  // Ulang dengan angka 2: "anak2" -> "anak-anak".
  s = s.replaceAllMapped(RegExp(r'\b([A-Za-z]{3,})2\b'), (m) => '${m[1]}-${m[1]}');
  return s;
}

/// Ringkas satu barang: "cek daftar konten yang mau diupload" -> "cek konten untuk diupload".
String _compress(String x) => _clean(
  x
      .replaceAll(RegExp(r'\b(?:yang|yg)\s+(?:mau|akan|harus|perlu|bakal|mesti)\s+', caseSensitive: false), 'untuk ')
      .replaceAll(RegExp(r'\b(?:dong|ya|sih|deh|nih|aja|saja)\b', caseSensitive: false), ' ')
      .replaceFirstMapped(RegExp(r'^((?:' + _verbRe + r')\s+)daftar\s+', caseSensitive: false), (m) => m[1]!)
      .replaceFirst(RegExp(r'^(?:terakhir|pertama|kedua|ketiga|lalu|terus|trus|abis\s+itu|habis\s+itu|setelah\s+itu|juga|sama)\s+', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' '),
);

final _verbRe = _verbs.map(RegExp.escape).join('|');

String? _verbOf(String item) {
  final w = item.trim().split(RegExp(r'\s+')).first.toLowerCase();
  return _verbs.contains(w) ? w : null;
}

/// "mau cek A, B, C, kontak X, dan terakhir Y" -> barang dengan kata kerja yang diteruskan.
/// Null kalau kalimatnya bukan daftar (kurang dari tiga bagian).
List<String>? _leadList(String text) {
  final parts = [for (final p in text.split(_itemSep)) _clean(p)].where((p) => p.isNotEmpty).toList();
  if (parts.length < 3) return null;
  parts[0] = parts[0].replaceFirst(
    RegExp(r'^(?:(?:nanti|aku|saya|gue|gw|terus|trus|hari\s+ini)\s+)*(?:mau|akan|harus|perlu|ingin|kudu|wajib|bakal)\s+', caseSensitive: false),
    '',
  );
  String? lead;
  final out = <String>[];
  for (final raw in parts) {
    var item = _compress(raw);
    if (item.isEmpty) continue;
    final v = _verbOf(item);
    if (v != null) {
      lead ??= v;
    } else if (lead != null) {
      item = '$lead $item';
    }
    out.add(_cap(item));
  }
  return out.length < 2 ? null : out;
}

/// Judul ringkas dari beberapa langkah: kata kerja yang paling sering + topik yang berulang.
/// [Cek konten untuk diupload, Cek konten untuk diedit, Kontak vendor meta ads, Benerin meta ads] -> "Cek konten & meta ads".
String summarize(List<String> items, {String? listName}) {
  final verbs = <String, int>{};
  for (final i in items) {
    final v = _verbOf(i);
    if (v != null) verbs[v] = (verbs[v] ?? 0) + 1;
  }
  final top = verbs.entries.where((e) => e.value * 2 >= items.length).map((e) => e.key).firstOrNull;
  final count = <String, int>{}, order = <String>[];
  final tokens = [
    for (final i in items) [for (final w in RegExp(r'[a-z0-9-]+').allMatches(i.toLowerCase())) w[0]!],
  ];
  bool skip(String w) => w.length < 3 || _stop.contains(w) || _verbs.contains(w) || RegExp(r'^di[a-z]{4,}$').hasMatch(w);
  for (final t in tokens) {
    for (final w in t.toSet()) {
      if (skip(w)) continue;
      if (!count.containsKey(w)) order.add(w);
      count[w] = (count[w] ?? 0) + 1;
    }
  }
  final rep = order.where((w) => count[w]! >= 2).toList();
  // Gabungkan kata yang selalu berdampingan ("meta ads").
  final topics = <String>[];
  for (var i = 0; i < rep.length; i++) {
    final w = rep[i];
    if (i + 1 < rep.length && tokens.any((t) => [for (var j = 0; j + 1 < t.length; j++) '${t[j]} ${t[j + 1]}'].contains('$w ${rep[i + 1]}'))) {
      topics.add('$w ${rep[i + 1]}');
      i++;
    } else {
      topics.add(w);
    }
  }
  if (topics.isEmpty) {
    if (items.length == 2 && (items[0].length + items[1].length) <= 40) return '${items[0]} & ${items[1][0].toLowerCase()}${items[1].substring(1)}';
    return listName == null ? items.first : 'Urusan ${listName.toLowerCase()}';
  }
  final topic = topics.take(2).join(' & ');
  return _cap('${top ?? 'urus'} $topic');
}

/// Pahami satu ketikan jadi satu atau beberapa tugas.
/// - Kalimat pengingat dengan sasaran sendiri ("ingetin aku 10 menit sebelum jam 5 untuk jemput anak") jadi tugas sendiri.
/// - Daftar dengan kata kerja ("mau cek A, B, C, kontak X") jadi langkah yang ringkas, judulnya diringkas.
/// - Langkah dari bidang berbeda ([listFor] menebak list tiap langkah) dipisah jadi tugas per list.
List<TaskDraft> understand(String input, DateTime now, {String? Function(String text)? listFor, List<TaskRef> known = const []}) {
  final text = normalizeChat(input).trim();
  if (text.isEmpty) return const [];
  final today = dateOnly(now);
  final remindRe = RegExp(r'^(?:tolong\s+)?(?:ingetin|ingatkan|ingatin|ingetkan|remind|alarm)\b', caseSensitive: false);
  final clauses = text
      .split(
        RegExp(
          // Kalimat, baris, ", ingetin ...", "jadi ingetin ...", dan "terus (kemudian) besoknya ..." (ganti hari).
          r'(?<=[.!?])\s+|\n+|(?:,\s*|\s+(?:jadi|terus|trus|dan|tolong|nanti|ya)\s+)(?=(?:tolong\s+)?(?:ingetin|ingatkan|ingatin|ingetkan|remind|alarm)\b)'
                  r'|[,\s]+(?:(?:terus|trus|lalu|kemudian|abis\s+itu|habis\s+itu|setelah\s+itu|dan)\s+)+(?=(?:[a-z]+\s+){0,2}?' +
              _dayWordRe +
              r')',
          caseSensitive: false,
        ),
      )
      .map((c) => c.trim())
      .where((c) => c.isNotEmpty)
      .toList();

  final extra = <TaskDraft>[];
  var main = <String>[];
  // Pengingat tanpa sasaran ("jadi ingetin pas pagi harinya ya") menempel ke kalimat tepat sebelumnya.
  var mainRem = <Set<ReminderOffset>>[];
  var mainMin = <int?>[];
  final looseRem = <ReminderOffset>{};
  for (final c in clauses) {
    if (clauses.length > 1 && remindRe.hasMatch(c)) {
      final p = parseQuick(c, now);
      final rest = p.title;
      final forM = RegExp(r'\b(?:untuk|buat|biar|supaya)\s+(.+)$', caseSensitive: false).firstMatch(rest);
      final target = _compress(
        (forM?[1] ?? rest).replaceAll(
          RegExp(r'\b(?:aku|saya|gue|gw|ya|dong|yah|pas|di|pada|waktu|harinya|hari|pulang\s+kantor|pulang\s+kerja)\b', caseSensitive: false),
          ' ',
        ),
      );
      if (target.split(' ').where((w) => w.length > 1).isEmpty) {
        final rem = p.reminders.isEmpty ? {ReminderOffset.atDue} : p.reminders;
        if (main.isEmpty) {
          looseRem.addAll(rem);
        } else {
          mainRem.last.addAll(rem);
          mainMin[mainMin.length - 1] ??= p.minutes;
        }
        continue;
      }
      extra.add(
        TaskDraft(
          title: _cap(target),
          dueDate: p.dueDate ?? today,
          minutes: p.minutes,
          reminders: p.reminders.isEmpty ? {ReminderOffset.atDue} : p.reminders,
          priority: p.priority,
          listName: p.listName ?? listFor?.call(target),
        ),
      );
    } else {
      main.add(c);
      mainRem.add({...looseRem});
      mainMin.add(null);
      looseRem.clear();
    }
  }

  // Cerita, bukan tugas ("Aku suka kebab."): disimpan di catatan, tidak jadi judul.
  final chatter = <String>[];
  if (main.length > 1) {
    final keep = [for (final c in main) !_isChatter(c)];
    if (keep.contains(true) && keep.contains(false)) {
      chatter.addAll([
        for (final (i, c) in main.indexed)
          if (!keep[i]) c,
      ]);
      main = [
        for (final (i, c) in main.indexed)
          if (keep[i]) c,
      ];
      mainRem = [
        for (final (i, r) in mainRem.indexed)
          if (keep[i]) r,
      ];
      mainMin = [
        for (final (i, m) in mainMin.indexed)
          if (keep[i]) m,
      ];
    }
  }

  // Beberapa kalimat yang masing-masing aksi sendiri ("Beli kebab jam 5. Terus ambil laundry") atau hari sendiri
  // ("lusa belanja, terus besoknya bayar SPP") jadi tugas masing-masing, kecuali kalimatnya membentuk satu daftar
  // ("Masuk kerja. Antara lain cek A, cek B").
  final separate =
      main.length > 1 &&
      parseQuick(main.join(' '), now).steps.isEmpty &&
      main.skip(1).every((c) => _verbOf(_stripLead(_relDay(c).$1)) != null || RegExp(_dayWordRe, caseSensitive: false).hasMatch(c));
  final groups = <(String, Set<ReminderOffset>, int?)>[
    if (separate)
      for (final (i, c) in main.indexed) (c, mainRem[i], mainMin[i])
    else if (main.isNotEmpty)
      (main.join(' '), {for (final r in mainRem) ...r}, mainMin.whereType<int>().firstOrNull),
  ];

  final drafts = <TaskDraft>[];
  DateTime? carryDate;
  for (final (g, rem, mins) in groups) {
    // "besoknya (lagi)": sehari setelah tugas sebelumnya, bukan sehari setelah hari ini.
    final (text, rel) = _relDay(g);
    final made = _draftsFor(_stripLead(text), now, listFor: listFor, extra: extra, reminders: rem);
    final relDate = rel == 0 ? null : (carryDate ?? today).add(Duration(days: rel));
    for (final d in made) {
      var x = d;
      if (relDate != null) {
        x = x.copyWith(dueDate: relDate);
      } else if (x.dueDate == null && carryDate != null) {
        x = x.copyWith(dueDate: carryDate);
      }
      if (x.minutes == null && mins != null) x = x.copyWith(minutes: mins);
      drafts.add(x);
    }
    carryDate = made.isEmpty ? carryDate : (drafts.last.dueDate ?? carryDate);
  }
  if (chatter.isNotEmpty && drafts.isNotEmpty) {
    final d = drafts.first;
    drafts[0] = d.copyWith(notes: [if (d.notes.isNotEmpty) d.notes, ...chatter].join('\n'));
  }

  // "... setelah beli kebab": jadwal (dan list, kalau belum ketebak) mengikuti tugas yang disebut.
  final all = [...drafts, ...extra];
  for (var i = 0; i < all.length; i++) {
    final d = all[i];
    final m = RegExp(r'^(.+?)\s+(setelah|sesudah|sehabis|habis|abis|sebelum)\s+(.+)$', caseSensitive: false).firstMatch(d.title);
    if (m == null) continue;
    final ref = _findRef(m[3]!, [
      for (final (j, o) in all.indexed)
        if (j != i) (title: o.title, dueDate: o.dueDate, minutes: o.minutes, listName: o.listName),
      ...known,
    ]);
    if (ref == null) continue;
    final before = m[2]!.toLowerCase() == 'sebelum';
    final mins = d.minutes ?? (ref.minutes == null ? null : (ref.minutes! + (before ? -30 : 30)).clamp(0, 24 * 60 - 1));
    all[i] = d.copyWith(
      title: _cap(_clean(m[1]!)),
      dueDate: ref.dueDate ?? d.dueDate,
      minutes: mins,
      listName: d.listName ?? ref.listName,
      clearMinutes: mins == null,
    );
  }
  return all;
}

/// Tugas yang sudah ada (atau yang baru ditulis), untuk "setelah X" / "sebelum X".
typedef TaskRef = ({String title, DateTime? dueDate, int? minutes, String? listName});

TaskRef? _findRef(String phrase, List<TaskRef> refs) {
  Set<String> words(String x) => {
    for (final m in RegExp(r'[a-z0-9-]{3,}').allMatches(x.toLowerCase()))
      if (!_stop.contains(m[0])) m[0]!,
  };
  final want = words(phrase);
  if (want.isEmpty) return null;
  TaskRef? best;
  var bestScore = 0.0;
  for (final r in refs) {
    final have = words(r.title);
    final hit = want.intersection(have).length;
    final score = hit / want.length;
    if (hit > 0 && score >= .6 && score > bestScore) {
      best = r;
      bestScore = score;
    }
  }
  return best;
}

/// Kata sambung dan niat di depan kalimat: "terus sama sekalian ambil laundry" -> "ambil laundry".
String _stripLead(String c) {
  final out = c.trim().replaceFirst(
    RegExp(
      r'^(?:(?:terus|trus|lalu|kemudian|sama|sekalian|juga|dan|abis\s+itu|habis\s+itu|setelah\s+itu|nanti(?!\s+(?:pagi|siang|sore|malam))|aku|saya|gue|gw|mau|akan|harus|perlu|ingin|kudu|bakal|untuk|buat)[\s,]+)+',
      caseSensitive: false,
    ),
    '',
  );
  return out.isEmpty ? c.trim() : out;
}

/// Kata hari yang menandai tugas di hari lain.
const _dayWordRe =
    r'\b(?:besoknya|keesokan|lusanya|hari\s+berikutnya|besok|lusa|minggu\s+depan|pekan\s+depan|tanggal|tgl|senin|selasa|rabu|kamis|jumat|sabtu|minggu)\b';

/// "besoknya (lagi)" / "keesokan harinya" / "lusanya": dibuang dari kalimat, dikembalikan sebagai jarak hari.
(String, int) _relDay(String c) {
  final m = RegExp(r'\b(besoknya|keesokan(?:\s+hari(?:nya)?)?|hari\s+berikutnya|lusanya)(?:\s+lagi)?\b', caseSensitive: false).firstMatch(c);
  if (m == null) return (c, 0);
  final rest = '${c.substring(0, m.start)} ${c.substring(m.end)}'.replaceAll(RegExp(r'\s+'), ' ').trim();
  return (rest, m[1]!.toLowerCase() == 'lusanya' ? 2 : 1);
}

/// "beli makanan beli buku beli seragam" -> "beli makanan, beli buku, beli seragam" (kata kerja yang diulang memisah barang).
String _commaRepeatedVerbs(String c) {
  for (final v in RegExp(r'[a-z]+', caseSensitive: false).allMatches(c).map((m) => m[0]!.toLowerCase()).toSet()) {
    if (!_verbs.contains(v) || v == 'ke') continue;
    final re = RegExp('(?<![,;]\\s?)\\s+(?=$v\\b)', caseSensitive: false);
    if (RegExp('\\b$v\\b', caseSensitive: false).allMatches(c).length >= 2) c = c.replaceAll(re, ', ');
  }
  return c;
}

/// Kalimat panjang dengan tujuan dan tambahan: "keluar anterin ayah ibu ke mall untuk temenin belanja tapi aku juga
/// ada agenda lain di mall yang sama untuk beli makanan beli buku" -> judul "Anterin ayah ibu ke mall" dan detail
/// "Temenin belanja", "Beli makanan", "Beli buku". Bagian tanpa aksi (cerita) dibuang.
(String, List<String>, int?)? _purposeDetails(String text) {
  final verb = '(?:${_verbs.where((v) => v != 'ke').map(RegExp.escape).join('|')})';
  final parts = text
      .split(RegExp(r'\s+(?:tapi|tetapi|namun|plus|sekalian)\s+|\s+(?:katanya\s+)?(?:untuk|buat|biar|supaya)\s+(?=' + verb + r'\b)', caseSensitive: false))
      .map((x) => x.trim())
      .where((x) => x.isNotEmpty)
      .toList();
  if (parts.length < 2) return null;
  String tidy(String x) => _clean(
    _stripLead(x)
        .replaceAll(RegExp(r'\b(?:aku|saya)\s+juga\b|\bagak\b|\bkatanya\b|\bada\s+agenda(?:\s+lain)?\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\b(?:di\s+)?(?:\w+\s+)?(?:yang|yg)\s+sama\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' '),
  );
  var title = tidy(parts.first).replaceFirst(RegExp(r'^(?:keluar|pergi|jalan)\s+(?=' + verb + r'\b)', caseSensitive: false), '');
  final details = <String>[];
  for (final x in parts.skip(1)) {
    final t = _stripLead(tidy(x));
    if (_verbOf(t) == null) continue; // cerita / konteks, bukan aksi
    for (final item in _commaRepeatedVerbs(t).split(_itemSep)) {
      final c = _compress(item);
      if (c.isNotEmpty) details.add(_cap(c));
    }
  }
  if (details.isEmpty || title.isEmpty) return null;
  // "agenda lain malam": bagian hari yang berdiri sendiri (bukan "makan malam") jadi jamnya.
  final pod = RegExp(r'(?<!makan\s|sarapan\s)\b(pagi|siang|sore|malam)\b', caseSensitive: false).firstMatch(text);
  return (_cap(title), details, pod == null ? null : _partOfDay[pod[1]!.toLowerCase()]);
}

/// Kalimat cerita tanpa aksi dan tanpa jadwal: "Aku suka kebab.", "Soalnya lagi pengen."
bool _isChatter(String c) {
  final t = c.trim();
  if (!RegExp(r'^(?:aku|saya|gue|gw|soalnya|karena|kayaknya|btw|lagi|pokoknya)\b', caseSensitive: false).hasMatch(t)) return false;
  if (RegExp(r'[a-z]+', caseSensitive: false).allMatches(t).any((m) => _verbs.contains(m[0]!.toLowerCase()) && m[0]!.toLowerCase() != 'ke')) return false;
  final p = parseQuick(t, DateTime(2000));
  return p.minutes == null && p.dueDate == null && p.reminders.isEmpty;
}

List<TaskDraft> _draftsFor(
  String mainText,
  DateTime now, {
  required String? Function(String text)? listFor,
  required List<TaskDraft> extra,
  required Set<ReminderOffset> reminders,
}) {
  final drafts = <TaskDraft>[];
  final p = parseQuick(mainText, now);
  final mainReminders = reminders;
  {
    var title = _cap(_stripLead(p.title));
    var steps = [for (final s in p.steps) _cap(_compress(s))];
    var summarized = false;
    int? podMinutes;
    var purposed = false;
    if (steps.isEmpty) {
      if (_purposeDetails(title) case (final t, final d, final pod)) {
        title = t;
        steps = d;
        podMinutes = pod;
        purposed = true;
      } else if (_leadList(_commaRepeatedVerbs(title)) case final lead?) {
        steps = lead;
        summarized = true;
      }
    }
    // Belanja: "beli telur, susu, roti" -> Belanja dengan barangnya.
    if (summarized && steps.every((s) => const {'beli', 'belanja'}.contains(_verbOf(s)) || _verbOf(s) == null)) {
      title = 'Belanja';
      steps = [for (final s in steps) _cap(s.replaceFirst(RegExp(r'^(?:beli|belanja)\s+', caseSensitive: false), ''))];
      summarized = false;
    }
    // Langkah yang sudah jadi tugas pengingat tidak diulang.
    bool same(String a, String b) {
      Set<String> w(String x) => RegExp(r'[a-z0-9-]{3,}').allMatches(x.toLowerCase()).map((m) => m[0]!).toSet();
      final x = w(a), y = w(b);
      return x.isNotEmpty && y.isNotEmpty && x.intersection(y).length * 2 >= (x.length < y.length ? x.length : y.length) + 1;
    }

    steps = steps.where((s) => !extra.any((e) => same(s, e.title))).toList();

    // Kelompokkan menurut list; langkah tanpa petunjuk ikut kelompok terbesar.
    final explicit = p.listName;
    final groups = <String?, List<String>>{};
    // Detail dari satu kepergian ("ke mall untuk ... beli buku") tetap satu tugas.
    if (explicit == null && listFor != null && steps.length >= 2 && !purposed) {
      for (final s in steps) {
        (groups[listFor(s)] ??= []).add(s);
      }
    }
    final named = groups.keys.whereType<String>().toList();
    TaskDraft draft(String t, List<String> st, String? list, {bool withNotes = false}) => TaskDraft(
      title: t,
      steps: st,
      dueDate: p.dueDate,
      minutes: p.minutes ?? podMinutes,
      reminders: {...p.reminders, ...mainReminders},
      priority: p.priority,
      repeat: p.repeat,
      listName: list,
      notes: withNotes ? p.notes : '',
    );
    if (named.length >= 2) {
      final loose = groups[null] ?? const <String>[];
      named.sort((a, b) => groups[b]!.length.compareTo(groups[a]!.length));
      for (final (i, name) in named.indexed) {
        final st = [...groups[name]!, if (i == 0) ...loose];
        if (st.length == 1) {
          drafts.add(draft(st.single, const [], name));
        } else {
          drafts.add(draft(i == 0 && !summarized && title.isNotEmpty ? title : summarize(st, listName: name), st, name, withNotes: i == 0));
        }
      }
    } else {
      final list = explicit ?? (named.isEmpty ? listFor?.call(mainText) : named.single);
      if (summarized) title = summarize(steps, listName: list);
      if (steps.length == 1 && title.isEmpty) {
        title = steps.single;
        steps = [];
      }
      if (title.isNotEmpty || steps.isNotEmpty) drafts.add(draft(title.isEmpty ? steps.removeAt(0) : title, steps, list, withNotes: true));
    }
  }
  return drafts;
}
