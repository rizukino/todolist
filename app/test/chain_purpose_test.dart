import 'package:flutter_test/flutter_test.dart';
import 'package:beres/domain/quick_parse.dart';
import 'package:beres/domain/recurrence.dart';

void main() {
  final now = DateTime(2026, 12, 7, 9);
  List<TaskDraft> read(String s) => understand(normalizeChat(s), now, listFor: (_) => 'Pribadi');

  test('rantai hari: lusa lalu besoknya lagi jadi dua hari berbeda', () {
    final d = read('Lusa aku untuk belanja bahan masakan terus kemudian besoknya lagi aku mau bayar SPP jadi ingetin pas di pagi harinya ya');
    expect(d.map((x) => x.title), ['Belanja bahan masakan', 'Bayar SPP']);
    expect(d[0].dueDate, DateTime(2026, 12, 9));
    expect(d[0].reminders, isEmpty);
    expect(d[1].dueDate, DateTime(2026, 12, 10));
    expect(d[1].minutes, 480);
    expect(d[1].reminders, {ReminderOffset.atDue});
  });

  test('satu kepergian dengan tujuan jadi satu tugas berdetail', () {
    final d = read(
      'Keluar anterin ayah ibu ke mall katanya untuk nemenin belanja tapi aku juga agak ada agenda lain malam di mall yang sama lokasi yang sama untuk beli makanan beli buku beli seragam anak-anak',
    );
    expect(d, hasLength(1));
    expect(d.single.title, 'Anterin ayah ibu ke mall');
    expect(d.single.minutes, 1140);
    expect(d.single.listName, 'Pribadi');
    expect(d.single.steps, ['Temenin belanja', 'Beli makanan', 'Beli buku', 'Beli seragam anak-anak']);
  });

  test('besok tetap besok, makan malam bukan jam', () {
    final d = read('Besok beli kebab jam 5 sore. Terus lusanya ambil laundry');
    expect(d.map((x) => x.dueDate), [DateTime(2026, 12, 8), DateTime(2026, 12, 10)]);
    final m = read('Masak makan malam');
    expect(m.single.minutes, isNull);
  });
}
