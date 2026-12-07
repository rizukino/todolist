import 'dart:convert';

import 'package:beres/data/repository.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Supabase pura-pura yang bisa dibuat "tanpa sinyal".
class _Cloud implements TaskRepository {
  @override
  Future<void> saveList(TaskList list, int order) async {}

  @override
  Future<void> deleteList(String listId) async {}

  bool online = true;
  final lists = [const TaskList(id: 'l1', name: 'Inbox', isInbox: true)];
  final tasks = <String, Task>{};
  final Map<String, Object> failOnId = {};
  Duration delay = Duration.zero;
  int inFlight = 0;
  int maxConcurrent = 0;

  Future<void> _enter() async {
    inFlight++;
    if (inFlight > maxConcurrent) maxConcurrent = inFlight;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  void _check(String? id) {
    if (id != null && failOnId.containsKey(id)) throw failOnId[id]!;
    if (!online) throw Exception('tidak ada sinyal');
  }

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    await _enter();
    try {
      _check(null);
      return (lists, tasks.values.toList());
    } finally {
      inFlight--;
    }
  }

  @override
  Future<void> upsert(Task task) async {
    await _enter();
    try {
      _check(task.id);
      tasks[task.id] = task;
    } finally {
      inFlight--;
    }
  }

  @override
  Future<void> delete(String taskId) async {
    await _enter();
    try {
      _check(taskId);
      tasks.remove(taskId);
    } finally {
      inFlight--;
    }
  }
}

void main() {
  late SharedPreferencesAsync prefs;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  test('perubahan saat sinyal hilang disimpan di perangkat lalu terkirim saat dibuka lagi', () async {
    final cloud = _Cloud()..tasks['a'] = Task(id: 'a', listId: 'l1', title: 'Bayar listrik');
    final repo = SyncedRepository(cloud, prefs);
    await repo.load();

    cloud.online = false;
    await repo.upsert(Task(id: 'b', listId: 'l1', title: 'Beli galon'));
    await repo.delete('a');
    expect(repo.offline, isTrue);
    expect(cloud.tasks.keys, ['a']);

    // Dibuka ulang tanpa sinyal: tampil salinan terakhir, bukan data contoh.
    final (_, offlineTasks) = await SyncedRepository(cloud, prefs).load();
    expect(offlineTasks.map((t) => t.title), ['Beli galon']);

    // Sinyal kembali: antrean terkirim.
    cloud.online = true;
    final (_, tasks) = await SyncedRepository(cloud, prefs).load();
    expect(cloud.tasks.keys, ['b']);
    expect(tasks.map((t) => t.title), ['Beli galon']);
  });

  test('tulis bersamaan di SyncedRepository dan LocalRepository berjalan berurutan tanpa tumpang tindih', () async {
    final cloud = _Cloud()..delay = const Duration(milliseconds: 15);
    final synced = SyncedRepository(cloud, prefs);
    await synced.load();

    await Future.wait([
      synced.upsert(Task(id: '1', listId: 'l1', title: 'Satu')),
      synced.upsert(Task(id: '2', listId: 'l1', title: 'Dua')),
      synced.upsert(Task(id: '1', listId: 'l1', title: 'Satu revisi')),
      synced.delete('2'),
    ]);
    expect(cloud.maxConcurrent, 1);
    expect(cloud.tasks.keys, ['1']);
    expect(cloud.tasks['1']!.title, 'Satu revisi');

    final local = LocalRepository(prefs);
    await local.load();
    await Future.wait([local.upsert(Task(id: 'x', listId: 'inbox', title: 'Awal')), local.upsert(Task(id: 'x', listId: 'inbox', title: 'Akhir'))]);
    final (_, reloaded) = await LocalRepository(prefs).load();
    expect(reloaded.firstWhere((t) => t.id == 'x').title, 'Akhir');
  });

  test('gagal di tengah antrean menyimpan perubahan yang sudah terkirim ke cloud_pending_v1', () async {
    final cloud = _Cloud()..online = false;
    final repo = SyncedRepository(cloud, prefs);
    await repo.load();
    await repo.upsert(Task(id: 'a', listId: 'l1', title: 'Terkirim duluan'));
    await repo.upsert(Task(id: 'b', listId: 'l1', title: 'Gagal di tengah'));

    // Saat sinyal kembali, 'a' berhasil lalu 'b' gagal karena gangguan jaringan.
    cloud
      ..online = true
      ..failOnId['b'] = Exception('putus di tengah');
    await repo.load();

    expect(repo.offline, isTrue);
    expect(cloud.tasks.keys, ['a']);
    final pendingRaw = jsonDecode((await prefs.getString('cloud_pending_v1'))!) as Map<String, dynamic>;
    expect(pendingRaw.keys, ['b']); // 'a' tidak tertinggal dobel di antrean
  });

  test('PostgrestException: 4xx dicatat di lastError lalu dibuang dari antrean; 5xx tetap diantre', () async {
    final cloud = _Cloud();
    final repo = SyncedRepository(cloud, prefs);
    await repo.load();

    cloud.failOnId['bad400'] = const PostgrestException(message: 'invalid input syntax for type uuid', code: '22P02');
    await repo.upsert(Task(id: 'bad400', listId: 'l1', title: 'Rusak'));
    expect(repo.lastError, contains('22P02'));
    expect(repo.offline, isFalse);
    final after4xx = jsonDecode((await prefs.getString('cloud_pending_v1'))!) as Map<String, dynamic>;
    expect(after4xx, isEmpty);

    cloud.failOnId['err503'] = const PostgrestException(message: 'Service Unavailable', code: '503');
    await repo.upsert(Task(id: 'err503', listId: 'l1', title: 'Tunggu server'));
    expect(repo.lastError, contains('503'));
    expect(repo.offline, isTrue);
    final after5xx = jsonDecode((await prefs.getString('cloud_pending_v1'))!) as Map<String, dynamic>;
    expect(after5xx.keys, ['err503']);
  });
}
