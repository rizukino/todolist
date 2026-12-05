import 'beres_theme.dart';

/// Gaya bahasa per tema (spec bagian 7).
class BeresCopy {
  const BeresCopy._(this.today, this.addHint, this._late, this.tryIt, this._progress, this.emptyToday, this.later);

  final String today, addHint, tryIt, emptyToday, later;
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
          ),
        BeresThemeId.tangguh => BeresCopy._(
            'Misi hari ini',
            'Tambah misi',
            (d) => d == 1 ? 'Ketinggalan sejak kemarin' : 'Ketinggalan $d hari',
            'Coba centang misi pertamamu',
            (d, n) => d == n ? 'Semua misi tuntas. Mantap!' : 'dari $n misi tuntas',
            'Belum ada misi hari ini. Tambahkan satu, langsung jalan.',
            'Bagian ini masih dikerjakan.',
          ),
        BeresThemeId.kalem => BeresCopy._(
            'Hari ini',
            'Tambah tugas',
            (d) => d == 1 ? 'Lewat tenggat kemarin' : 'Lewat tenggat $d hari',
            'Coba centang tugas pertama',
            (d, n) => d == n ? 'Semua selesai. Saatnya istirahat.' : '$d dari $n selesai. Hari masih panjang.',
            'Hari yang lapang. Tambahkan satu hal yang penting.',
            'Bagian ini segera hadir.',
          ),
      };
}
