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
}
