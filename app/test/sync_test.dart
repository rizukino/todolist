import 'package:beres/data/repository.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Supabase pura-pura yang bisa dibuat "tanpa sinyal".
class _Cloud implements TaskRepository {
  bool online = true;
  final lists = [const TaskList(id: 'l1', name: 'Inbox', isInbox: true)];
  final tasks = <String, Task>{};

  void _check() {
    if (!online) throw Exception('tidak ada sinyal');
  }

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    _check();
    return (lists, tasks.values.toList());
  }

  @override
  Future<void> upsert(Task task) async {
    _check();
    tasks[task.id] = task;
  }

  @override
  Future<void> delete(String taskId) async {
    _check();
    tasks.remove(taskId);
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
}
