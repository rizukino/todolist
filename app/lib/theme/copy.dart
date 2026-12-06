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
    required this.hero,
    required this.moodPrompt,
    required this.moods,
    required this.quotes,
  });

  final String today, addHint, tryIt, emptyToday, later;

  /// Kalimat besar di kartu pemandangan Hari ini.
  final String hero;

  /// Judul kartu mood dan lima label mood, dari paling berat (1) sampai paling baik (5).
  final String moodPrompt;
  final List<String> moods;

  /// Kutipan harian; dipilih bergantian menurut tanggal.
  final List<String> quotes;

  String quoteFor(DateTime day) => quotes[(day.year * 372 + day.month * 31 + day.day) % quotes.length];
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
      hero: 'Langkah kecil,\nkemajuan besar.',
      moodPrompt: 'Gimana perasaanmu hari ini?',
      moods: ['Berat banget', 'Kurang oke', 'Biasa aja', 'Lumayan senang', 'Senang banget'],
      quotes: [
        'Kamu nggak harus sempurna. Cukup mulai.',
        'Istirahat juga bagian dari produktif.',
        'Satu centang kecil tetap kemajuan.',
        'Hari ini, lakukan yang kamu bisa. Itu sudah cukup.',
        'Rayakan hal kecil, ya. Kamu pantas.',
        'Pelan-pelan juga sampai, kok.',
      ],
    ),
    BeresThemeId.tangguh => BeresCopy._(
      'Misi hari ini',
      'Tambah misi',
      (d) => d == 1 ? 'Ketinggalan sejak kemarin' : 'Ketinggalan $d hari',
      'Coba centang misi pertamamu',
      (d, n) => d == n ? 'Semua misi tuntas. Mantap!' : '$d dari $n misi tuntas',
      'Belum ada misi hari ini. Tambahkan satu, langsung jalan.',
      'Bagian ini masih dikerjakan.',
      hero: 'Satu misi,\nsatu waktu.',
      moodPrompt: 'Kondisi hari ini?',
      moods: ['Lagi drop', 'Kurang fit', 'Standar', 'Siap gas', 'Prima'],
      quotes: [
        'Disiplin mengalahkan mood.',
        'Tuntaskan yang paling berat dulu.',
        'Kemajuan kecil tetap kemajuan.',
        'Fokus satu, tuntaskan, lanjut.',
        'Rencana tanpa aksi cuma wacana.',
        'Mulai sekarang, rapikan sambil jalan.',
      ],
    ),
    BeresThemeId.kalem => BeresCopy._(
      'Hari ini',
      'Tambah tugas',
      (d) => d == 1 ? 'Lewat tenggat kemarin' : 'Lewat tenggat $d hari',
      'Coba centang tugas pertama',
      (d, n) => d == n ? 'Semua selesai. Saatnya istirahat.' : '$d dari $n selesai. Hari masih panjang.',
      'Hari yang lapang. Tambahkan satu hal yang penting.',
      'Bagian ini segera hadir.',
      hero: 'Pelan saja,\nasal sampai.',
      moodPrompt: 'Mood hari ini',
      moods: ['Sedih', 'Lelah', 'Datar', 'Tenang', 'Bahagia'],
      quotes: [
        'Hidup yang baik adalah rangkaian pilihan kecil.',
        'Tidak semua harus selesai hari ini.',
        'Tarik napas dulu, baru lanjut.',
        'Yang penting arahnya, bukan cepatnya.',
        'Rapi sedikit demi sedikit.',
        'Hari yang lapang juga hari yang baik.',
      ],
    ),
  };
}
