import 'package:beres/data/repository.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sabtu = DateTime(2026, 12, 5); // Sabtu

  group('RepeatRule.nextAfter', () {
    test('harian tiap 3 hari', () => expect(RepeatRule.daily(3).nextAfter(sabtu), DateTime(2026, 12, 8)));
    test('mingguan memilih hari terdekat', () {
      expect(RepeatRule.weekly({1, 4, 5}).nextAfter(sabtu), DateTime(2026, 12, 7)); // Senin
      expect(RepeatRule.weekly({6}).nextAfter(sabtu), DateTime(2026, 12, 12)); // Sabtu depan, bukan hari ini
    });
    test('bulanan menyeberang tahun', () => expect(RepeatRule.monthly({5}).nextAfter(sabtu), DateTime(2027, 1, 5)));
    test('bulanan tanggal 31 melewati bulan pendek', () {
      expect(RepeatRule.monthly({31}).nextAfter(DateTime(2027, 1, 31)), DateTime(2027, 3, 31));
      expect(RepeatRule.monthly({31}).skipsShortMonths, isTrue);
    });
    test('tidak berulang atau tidak valid', () {
      expect(const RepeatRule.none().nextAfter(sabtu), isNull);
      expect(RepeatRule.weekly({}).nextAfter(sabtu), isNull);
    });
  });

  group('teks', () {
    test('ringkasan pengulangan', () {
      expect(RepeatRule.weekly({5, 1, 4}).describe(), 'Tiap Senin, Kamis, dan Jumat');
      expect(RepeatRule.weekly({1, 2, 3, 4, 5}).describe(), 'Tiap hari kerja');
      expect(RepeatRule.monthly({20, 5}).describe(), 'Tiap bulan tanggal 5 dan 20');
      expect(RepeatRule.daily().describe(), 'Tiap hari');
    });
    test('ringkasan pengingat', () {
      expect(describeReminders({ReminderOffset.min30}), '30 menit sebelumnya');
      expect(
        describeReminders({ReminderOffset.day1, ReminderOffset.atDue, ReminderOffset.min10}, capital: true),
        'Saat tenggat, 10 menit, dan 1 hari sebelumnya',
      );
      expect(describeReminders({}), 'Tanpa pengingat');
    });
    test('tanggal dan jam', () {
      expect(formatTanggal(DateTime(2027, 1, 5)), 'Selasa, 5 Januari 2027');
      expect(formatJam(16 * 60 + 30), '16.30');
    });
  });

  test('RRULE bolak-balik', () {
    for (final r in [
      RepeatRule.daily(2),
      RepeatRule.weekly({1, 7}),
      RepeatRule.monthly({1, 15}),
      const RepeatRule.none(),
    ]) {
      expect(RepeatRule.fromRRule(r.toRRule()), r);
    }
    expect(RepeatRule.weekly({1, 7}).toRRule(), 'FREQ=WEEKLY;BYDAY=MO,SU');
  });

  test('urutan Hari Ini: lewat tenggat, prioritas, jam, selesai di bawah', () {
    Task t(String id, {DateTime? due, Priority p = Priority.medium, int? m, bool done = false}) =>
        Task(id: id, listId: 'l', title: id, dueDate: due ?? sabtu, priority: p, dueMinutes: m, completedAt: done ? sabtu : null);
    final sorted = sortForToday([
      t('selesai', done: true),
      t('sore', m: 16 * 60),
      t('penting', p: Priority.high, m: 10 * 60),
      t('telat', due: DateTime(2026, 12, 4)),
      t('pagi', m: 8 * 60),
    ], sabtu);
    expect(sorted.map((e) => e.id), ['telat', 'penting', 'pagi', 'sore', 'selesai']);
  });

  test('kejadian berikutnya mereset langkah, pengingat terjadwal, dan memakai UUID v4 valid', () {
    final uuidV4 = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final task = Task(
      id: newId(),
      listId: 'l',
      title: 'Laporan',
      dueDate: sabtu,
      dueMinutes: 600,
      repeat: RepeatRule.monthly({5}),
      reminders: {ReminderOffset.min30},
      subtasks: [
        Subtask(id: newId(), title: 'x', done: true),
        Subtask(id: newId(), title: 'y', done: false),
      ],
    );
    final next = task.nextOccurrence(newId);
    expect(next.dueDate, DateTime(2027, 1, 5));
    expect(next.subtasks.every((s) => !s.done), isTrue);
    expect(next.reminderTimes(), [DateTime(2027, 1, 5, 9, 30)]);
    expect(uuidV4.hasMatch(next.id), isTrue);
    expect(next.id, isNot(task.id));
    for (final (i, s) in next.subtasks.indexed) {
      expect(uuidV4.hasMatch(s.id), isTrue, reason: 'subtask $i id harus UUID v4: ${s.id}');
      expect(s.id, isNot(task.subtasks[i].id));
    }
    expect(next.subtasks.map((s) => s.id).toSet(), hasLength(2));
  });
}
