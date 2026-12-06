import 'dart:convert';

import 'package:beres/data/repository.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync prefs;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  test('data lama tanpa id tetap: Alya jadi Malik, Miqdad ditambah, isian pengguna tetap', () async {
    final old = [
      Task(id: 'a', listId: 'keluarga', title: 'Jemput Alya les piano'),
      Task(
        id: 'b',
        listId: 'rumah',
        title: 'Belanja mingguan',
        subtasks: [Subtask(id: 's', title: 'Gula')],
      ),
    ];
    await prefs.setString('tasks_v1', jsonEncode([for (final t in old) taskToJson(t)]));
    await prefs.setString('seed_v', '2');

    final (_, tasks) = await LocalRepository(prefs).load();
    expect(tasks.map((t) => t.title), ['Jemput Malik les piano', 'Belanja mingguan', 'Ambil rapor Miqdad']);
    expect(tasks[1].subtasks.single.title, 'Gula');

    final (_, again) = await LocalRepository(prefs).load();
    expect(again, hasLength(3));
  });

  test('contoh berubah: yang belum disentuh diperbarui, yang diubah atau dihapus pengguna tetap', () async {
    final (_, seed) = await InMemoryRepository().load();
    final snapshot = jsonEncode([for (final t in seed) taskToJson(t)]);
    // Seolah contoh versi lama: judul "SIM" beda. Pengguna mengubah satu contoh dan menghapus satu.
    final oldSeed = [for (final t in seed) taskFromJson(taskToJson(t))]..first.title = 'Perpanjang SIM lama';
    final stored = [for (final t in oldSeed) taskFromJson(taskToJson(t))];
    stored[1].title = 'Diubah pengguna';
    final deleted = stored.removeAt(2).id;

    final out = LocalRepository.refreshSeed(stored, seed, jsonEncode([for (final t in oldSeed) taskToJson(t)]));
    expect(out.first.title, 'Perpanjang SIM');
    expect(out[1].title, 'Diubah pengguna');
    expect(out.any((t) => t.id == deleted), isFalse);
    expect(snapshot, isNotEmpty);
  });

  test('migrasi seed_v 3 ke 4 tanpa kunci budget/price memperbarui contoh utuh dan menjaga editan pengguna', () async {
    final (_, currentSeed) = await InMemoryRepository().load();
    Map<String, dynamic> toLegacyV3(Task t) {
      final m = taskToJson(t)..remove('budget');
      m['steps'] = [for (final s in (m['steps'] as List)) Map<String, dynamic>.from(s as Map)..remove('price')];
      return m;
    }

    // Snapshot v3: belum punya kolom budget di task maupun price di steps.
    final v3Snapshot = [for (final t in currentSeed) toLegacyV3(t)];
    // Di v3, "Belanja mingguan" belum punya harga/budget; user juga sudah mengedit "Perpanjang SIM".
    final v3Tasks = [for (final t in currentSeed) toLegacyV3(t)];
    v3Tasks[0]['title'] = 'Perpanjang SIM A & C'; // diedit pengguna

    await prefs.setString('tasks_v1', jsonEncode(v3Tasks));
    await prefs.setString('seed_snapshot', jsonEncode(v3Snapshot));
    await prefs.setString('seed_v', '3');

    final (_, loaded) = await LocalRepository(prefs).load();
    final sim = loaded.firstWhere((t) => t.id == currentSeed[0].id);
    final belanja = loaded.firstWhere((t) => t.title == 'Belanja mingguan');

    expect(sim.title, 'Perpanjang SIM A & C'); // editan pengguna aman
    expect(belanja.budget, 400000); // contoh utuh naik ke v4
    expect(belanja.subtasks.first.price, 78000);
    expect(await prefs.getString('seed_v'), '${LocalRepository.seedVersion}');
  });

  test('JSON dengan nilai enum asing, prioritas di luar batas, atau satu baris rusak tetap aman dibaca', () async {
    final good = taskToJson(Task(id: 'ok-1', listId: 'inbox', title: 'Aman'))
      ..['priority'] = 99
      ..['reminders'] = ['min30', 'enum_masa_depan'];
    await prefs.setString(
      'tasks_v1',
      jsonEncode([
        good,
        {'rusak': 123},
      ]),
    );
    await prefs.setString('seed_snapshot', '{bukan-json-list');
    await prefs.setString('seed_v', '3');

    final (_, tasks) = await LocalRepository(prefs).load();
    expect(tasks, hasLength(1));
    expect(tasks.single.id, 'ok-1');
    expect(tasks.single.priority, Priority.high);
    expect(tasks.single.reminders.map((r) => r.name), ['min30']);
  });
}
