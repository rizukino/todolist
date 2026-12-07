import 'package:flutter_test/flutter_test.dart';
import 'package:beres/domain/care.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';

void main() {
  final now = DateTime(2026, 12, 7, 13, 5);

  test('pengingat badan mati sampai dinyalakan', () {
    expect(careAlarms(const CareSettings(), now), isEmpty);
  });

  test('jam yang sudah lewat pindah ke besok, semuanya harian', () {
    final a = careAlarms(const CareSettings(meals: true, water: true, sleep: true, sleepAt: 22 * 60), now);
    expect(a.where((x) => x.title == 'Sarapan dulu').single.at, DateTime(2026, 12, 8, 7));
    expect(a.where((x) => x.title == 'Waktunya makan malam').single.at, DateTime(2026, 12, 7, 19));
    expect(a.where((x) => x.title == 'Minum air dulu'), hasLength(waterTimes.length));
    expect(a.where((x) => x.title == 'Siap-siap tidur').single.at, DateTime(2026, 12, 7, 22));
    expect(a.every((x) => x.daily && x.channel == 'care'), isTrue);
    expect(a.map((x) => x.id).toSet(), hasLength(a.length));
  });

  test('pengingat tugas: jam tenggat dikurangi jarak, tanpa jam jadi 08.00, yang lewat dibuang', () {
    final tasks = [
      Task(id: 'a', listId: 'p', title: 'Bayar SPP', dueDate: DateTime(2026, 12, 10), reminders: {ReminderOffset.atDue}),
      Task(id: 'b', listId: 'p', title: 'Anterin ayah ibu', dueDate: DateTime(2026, 12, 7), dueMinutes: 19 * 60, reminders: {ReminderOffset.min30}),
      Task(id: 'c', listId: 'p', title: 'Sudah lewat', dueDate: DateTime(2026, 12, 7), dueMinutes: 9 * 60, reminders: {ReminderOffset.atDue}),
      Task(id: 'd', listId: 'p', title: 'Tanpa pengingat', dueDate: DateTime(2026, 12, 8)),
    ];
    final a = taskAlarms(tasks, now, listName: (_) => 'Pribadi');
    expect(a.map((x) => x.title), ['Anterin ayah ibu', 'Bayar SPP']);
    expect(a[0].at, DateTime(2026, 12, 7, 18, 30));
    expect(a[0].body, '30 menit lagi, jam 19.00 · Pribadi');
    expect(a[1].at, DateTime(2026, 12, 10, 8));
    expect(a[1].body, 'Hari ini · Pribadi');
  });
}
