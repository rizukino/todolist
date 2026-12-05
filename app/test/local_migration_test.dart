import 'dart:convert';

import 'package:beres/data/repository.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('data contoh lama: Alya jadi Malik, Miqdad ditambah, isian pengguna tetap', () async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    final prefs = SharedPreferencesAsync();
    final belanja = Task(id: 'b', listId: 'rumah', title: 'Belanja mingguan', subtasks: [Subtask(id: 's', title: 'Gula')]);
    final old = [Task(id: 'a', listId: 'keluarga', title: 'Jemput Alya les piano'), belanja];
    await prefs.setString('tasks_v1', jsonEncode([for (final t in old) taskToJson(t)]));

    final (_, tasks) = await LocalRepository(prefs).load();
    expect(tasks.map((t) => t.title), containsAll(['Jemput Malik les piano', 'Ambil rapor Miqdad']));
    expect(tasks.firstWhere((t) => t.id == 'b').subtasks.single.title, 'Gula');

    // Dibuka lagi: tidak menambah Miqdad dua kali.
    final (_, again) = await LocalRepository(prefs).load();
    expect(again.where((t) => t.title.contains('Miqdad')), hasLength(1));
  });
}
