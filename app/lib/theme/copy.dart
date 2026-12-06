import 'beres_theme.dart';

/// Gaya bahasa per tema (spec bagian 7).
class BeresCopy {
  const BeresCopy._(
    this.today,
    this.addHint,
    this._late,
    this.tryIt,
    this._progress,
    this.emptyToday,
    this.later, {
    required this.moodPrompt,
    required this.moods,
  });

  final String today, addHint, tryIt, emptyToday, later;

  /// Judul kartu mood dan lima label mood, dari paling berat (1) sampai paling baik (5).
  final String moodPrompt;
  final List<String> moods;

  final String Function(int done, int total) _progress;
  final String Function(int days) _late;

  String progress(int done, int total) => _progress(done, total);

  /// Teks untuk task yang lewat tenggat [days] hari, tanpa nada menghakimi.
  String late(int days) => _late(days);

  static BeresCopy of(BeresThemeId id) => switch (id) {
    BeresThemeId.mekar => BeresCopy._(
      'Hari ini',
      'Tambah sesuatu buat hari ini',
      (d) => d == 1 ? 'Kelewat kemarin, nggak apa-apa kok' : 'Kelewat $d hari, nggak apa-apa kok',
      'Coba centang, rasakan selebrasinya',
      (d, n) => d == n
          ? 'Yay, semua beres! Kamu keren banget hari ini.'
          : d == 0
          ? 'Mulai dari yang kecil dulu, ya.'
          : '$d dari $n beres. Pelan-pelan, yang penting jalan.',
      'Hari ini masih kosong nih. Mau mulai dari yang kecil dulu?',
      'Bagian ini lagi disiapin. Sabar sebentar, ya.',
      moodPrompt: 'Gimana perasaanmu hari ini?',
      moods: ['Berat banget', 'Kurang oke', 'Biasa aja', 'Lumayan senang', 'Senang banget'],
    ),
    BeresThemeId.tangguh => BeresCopy._(
      'Misi hari ini',
      'Tambah misi',
      (d) => d == 1 ? 'Ketinggalan sejak kemarin' : 'Ketinggalan $d hari',
      'Coba centang misi pertamamu',
      (d, n) => d == n ? 'Semua misi tuntas. Mantap!' : '$d dari $n misi tuntas',
      'Belum ada misi hari ini. Tambahkan satu, langsung jalan.',
      'Bagian ini masih dikerjakan.',
      moodPrompt: 'Kondisi hari ini?',
      moods: ['Lagi drop', 'Kurang fit', 'Standar', 'Siap gas', 'Prima'],
    ),
    BeresThemeId.kalem => BeresCopy._(
      'Hari ini',
      'Tambah tugas',
      (d) => d == 1 ? 'Lewat tenggat kemarin' : 'Lewat tenggat $d hari',
      'Coba centang tugas pertama',
      (d, n) => d == n ? 'Semua selesai. Saatnya istirahat.' : '$d dari $n selesai. Hari masih panjang.',
      'Hari yang lapang. Tambahkan satu hal yang penting.',
      'Bagian ini segera hadir.',
      moodPrompt: 'Mood hari ini',
      moods: ['Sedih', 'Lelah', 'Datar', 'Tenang', 'Bahagia'],
    ),
  };
}
