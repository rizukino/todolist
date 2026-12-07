import 'package:beres/domain/habit.dart';
import 'package:beres/domain/quick_parse.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 5, 16); // Sabtu

  test('kalimat lengkap: tanggal tiap bulan, jam malam, list, penting', () {
    final p = parseQuick('bayar listrik tiap tgl 20 jam 7 malam #rumah !', now);
    expect(p.title, 'Bayar listrik');
    expect(p.repeat.describe(), 'Tiap bulan tanggal 20');
    expect(p.dueDate, DateTime(2026, 12, 20));
    expect(p.minutes, 19 * 60);
    expect(p.listName, 'rumah');
    expect(p.priority, Priority.high);
  });

  test('besok, lusa, nama hari, tanggal dan bulan', () {
    expect(parseQuick('telepon ibu besok jam 10', now).dueDate, DateTime(2026, 12, 6));
    expect(parseQuick('servis motor lusa', now).dueDate, DateTime(2026, 12, 7));
    expect(
      parseQuick('rapat senin jam 9.30 pagi', now)..dueDate,
      isA<QuickParse>().having((p) => p.dueDate, 'tgl', DateTime(2026, 12, 7)).having((p) => p.minutes, 'jam', 570),
    );
    expect(parseQuick('bayar pajak 3 jan', now).dueDate, DateTime(2027, 1, 3));
    expect(parseQuick('arisan tgl 2', now).dueDate, DateTime(2027, 1, 2));
  });

  test('ulangi: hari kerja, tiap hari, tiap senin dan kamis', () {
    expect(parseQuick('stand up tiap hari kerja jam 9', now).repeat.describe(), 'Tiap hari kerja');
    expect(parseQuick('minum vitamin setiap hari', now).repeat.freq, RepeatFreq.daily);
    final p = parseQuick('les renang tiap senin dan kamis jam 4 sore', now);
    expect(p.repeat.weekdays, {1, 4});
    expect(p.minutes, 16 * 60);
    expect(p.dueDate, DateTime(2026, 12, 7));
    expect(p.title, 'Les renang');
  });

  test('kalimat biasa tidak berubah', () {
    final p = parseQuick('beli galon', now);
    expect(p.title, 'Beli galon');
    expect(p.dueDate, isNull);
    expect(p.chips(dateOnly(now)), isEmpty);
  });

  test('harga barang dan format rupiah', () {
    expect(splitPrice('Telur 1 kg 28rb'), ('Telur 1 kg', 28000));
    expect(splitPrice('Beras Rp 75.000'), ('Beras', 75000));
    expect(splitPrice('Minyak 38k'), ('Minyak', 38000));
    expect(splitPrice('Telur 2'), ('Telur 2', null));
    expect(rupiah(284000), 'Rp 284.000');
  });

  test('harga raksasa atau 0 tidak meluap atau melempar FormatException', () {
    const d25 = 'Beras 9999999999999999999999999';
    expect(splitPrice(d25), (d25, null));
    const jt16 = 'Rumah 9999999999999999jt';
    expect(splitPrice(jt16), (jt16, null));
    expect(splitPrice('Mobil 1000000jt'), ('Mobil 1000000jt', null));
    expect(splitPrice('Emas 999999jt'), ('Emas', 999999000000));
    expect(splitPrice('Air 0rb'), ('Air 0rb', null));
  });

  test('streak kebiasaan', () {
    final d = DateTime(2026, 12, 5);
    final h = Habit(
      id: 'h',
      name: 'Air',
      done: {d.subtract(const Duration(days: 1)), d.subtract(const Duration(days: 2)), d.subtract(const Duration(days: 4))},
    );
    expect(h.streak(d), 2);
    h.done.add(d);
    expect(h.streak(d), 3);
    expect(h.bestStreak(), 3);
  });

  test('tanggal yang tidak ada di bulan itu jatuh ke hari terakhir, bukan bulan depan', () {
    final nov = DateTime(2026, 11, 5);
    expect(parseQuick('bayar kos tgl 31', nov).dueDate, DateTime(2026, 11, 30));
    expect(parseQuick('servis motor 30 feb', now).dueDate, DateTime(2027, 2, 28));
  });

  test('"minggu" polos berarti pekan; hari Minggu ditulis "hari minggu"', () {
    final p = parseQuick('rapat evaluasi minggu ini', now);
    expect(p.title, 'Rapat evaluasi minggu ini');
    expect(p.dueDate, isNull);
    expect(parseQuick('cuci mobil hari minggu', now).dueDate, DateTime(2026, 12, 6));
    expect(parseQuick('arisan senin', now).dueDate, DateTime(2026, 12, 7));
  });

  group('bahasa sehari-hari', () {
    final now = DateTime(2026, 12, 7, 9); // Senin
    QuickParse q(String x) => parseQuick(x, now);

    test('kalimat panjang: judul, langkah dari "antara lain", jam teng, hari ini di tengah langkah', () {
      final p = q(
        'Masuk kerja jam 8 teng. ada beberapa list yg harus aku lakuin. antara lain cek meta ads, cek konten hari ini, dan cek jadwal shooting materi eastcoating di buduran.',
      );
      expect(p.title, 'Masuk kerja');
      expect(p.steps, ['Cek meta ads', 'Cek konten', 'Cek jadwal shooting materi eastcoating di buduran']);
      expect(p.minutes, 8 * 60);
      expect(p.dueDate, DateTime(2026, 12, 7));
      expect(p.notes, isEmpty); // kalimat pengantar dibuang
      expect(q('Masuk kerja teng. antara lain cek email').title, 'Masuk kerja');
    });

    test('penanda daftar lain: titik dua, yaitu, kalimat kedua berupa daftar', () {
      expect(q('belanja bulanan: telur 28rb, susu, roti tawar').steps, ['Telur 28rb', 'Susu', 'Roti tawar']);
      expect(q('Siapkan pagi yaitu anter anak sekolah dan beli bekal').steps, ['Anter anak sekolah', 'Beli bekal']);
      final p = q('Persiapan acara. cek sound, cek konsumsi, dan briefing panitia');
      expect(p.title, 'Persiapan acara');
      expect(p.steps, ['Cek sound', 'Cek konsumsi', 'Briefing panitia']);
      // Tanpa penanda, kalimat tetap judul utuh.
      expect(q('beli telur, susu, roti').title, 'Beli telur, susu, roti');
      expect(q('beli telur, susu, roti').steps, isEmpty);
      expect(q('Rapat: bahas budget').title, 'Rapat: bahas budget');
    });

    test('prioritas dan pengingat dari kata biasa', () {
      final p = q('rapat klien besok jam 10 penting, ingetin aku 30 menit sebelumnya');
      expect(p.title, 'Rapat klien');
      expect(p.priority, Priority.high);
      expect(p.reminders, {ReminderOffset.min30});
      expect(p.dueDate, DateTime(2026, 12, 8));
      expect(q('setor laporan urgent').priority, Priority.high);
      expect(q('beresin gudang kalau sempat').priority, Priority.low);
      expect(q('nonton film gak penting').priority, Priority.low);
      expect(q('kirim invoice sejam sebelumnya').reminders, {ReminderOffset.hour1});
      expect(q('jangan lupa bayar listrik').title, 'Bayar listrik');
      expect(q('jangan lupa bayar listrik').reminders, {ReminderOffset.atDue});
      expect(q('ingetin minum obat').reminders, {ReminderOffset.atDue});
      expect(q('Tulis 3 prioritas kerja hari ini').priority, isNull);
    });

    test('jam dan hari yang lazim diucapkan', () {
      expect(q('meeting 14.30 bahas budget').minutes, 14 * 60 + 30);
      expect(q('setor laporan jam setengah 3 sore').minutes, 14 * 60 + 30);
      expect(q('telpon mama nanti malam').minutes, 19 * 60);
      expect(q('lari besok pagi').dueDate, DateTime(2026, 12, 8));
      expect(q('makan malam bareng keluarga').minutes, isNull); // "makan malam" tetap judul
      expect(q('makan malam bareng keluarga').title, 'Makan malam bareng keluarga');
      expect(q('kirim invoice 3 hari lagi').dueDate, DateTime(2026, 12, 10));
      expect(q('beresin gudang akhir pekan').dueDate, DateTime(2026, 12, 12));
      expect(q('servis motor minggu depan').dueDate, DateTime(2026, 12, 14));
      expect(q('ambil paket bsk').dueDate, DateTime(2026, 12, 8));
      expect(q('ke bank, masuk ke list rumah').listName, 'rumah');
    });
  });
}
