import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BeresStore store;
  final now = DateTime(2026, 12, 5, 8);

  setUp(() async {
    store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now);
    await store.load();
  });

  test('Hari Ini berisi 5 contoh, yang lewat tenggat paling atas', () {
    final today = store.todayTasks;
    expect(today, hasLength(5));
    expect(today.first.title, 'Perpanjang SIM');
    expect(today.last.done, isTrue);
  });

  test('centang task berulang membuat kejadian berikutnya; batal centang menghapusnya', () {
    final laporan = store.todayTasks.firstWhere((t) => t.title.startsWith('Kirim laporan'));
    store.toggleDone(laporan.id);
    final next = store.tasksIn('kerja').where((t) => !t.done).single;
    expect(next.dueDate, DateTime(2027, 1, 5));
    expect(next.subtasks.every((s) => !s.done), isTrue);

    store.toggleDone(laporan.id);
    expect(store.tasksIn('kerja').where((t) => t.dueDate == DateTime(2027, 1, 5)), isEmpty);
  });

  test('semua beres hanya saat task terakhir dicentang', () {
    final open = store.todayTasks.where((t) => !t.done).toList();
    final results = [for (final t in open) store.toggleDone(t.id)];
    expect(results, [false, false, false, true]);
  });

  test('hapus bisa dibatalkan', () {
    final t = store.todayTasks.first;
    final removed = store.delete(t.id)!;
    expect(store.byId(t.id), isNull);
    store.restore(removed);
    expect(store.byId(t.id), isNotNull);
  });

  test('tambah cepat masuk Inbox untuk hari ini', () {
    final t = store.addQuick('  Beli galon ');
    expect(t.title, 'Beli galon');
    expect(store.listOf(t).isInbox, isTrue);
    expect(dateOnly(t.dueDate!), DateTime(2026, 12, 5));
  });

  test('task tersimpan dan terbaca ulang utuh (JSON)', () {
    for (final t in store.todayTasks) {
      final back = taskFromJson(taskToJson(t));
      expect(taskToJson(back), taskToJson(t));
    }
  });

  test('sapaan ikut jam dan nama; daftar ikut jenis task', () {
    expect(store.greeting, 'Selamat Pagi');
    store.userName = 'Salsa Nabila';
    expect(
      BeresStore(InMemoryRepository(), clock: () => DateTime(2026, 12, 5, 16))..userName = 'Salsa Nabila',
      isA<BeresStore>().having((s) => s.greeting, 'sapaan', 'Selamat Sore, Salsa Nabila'),
    );
    expect(store.greeting, 'Selamat Pagi, Salsa Nabila');
    final belanja = store.todayTasks.firstWhere((t) => t.title == 'Belanja mingguan');
    expect(itemWords(belanja).list, 'Daftar belanja');
    expect(belanja.subtasks, hasLength(6));
    expect(itemWords(store.todayTasks.firstWhere((t) => t.title.startsWith('Kirim'))).item, 'kegiatan');
  });

  test('lewat tenggat dihitung dalam hari', () {
    expect(store.daysLate(store.todayTasks.first), 1);
  });

  test('kalau Supabase gagal dibuka, pakai data di perangkat', () async {
    final repo = FallbackRepository(_Broken(), InMemoryRepository(clock: () => now));
    final s = BeresStore(repo, clock: () => now);
    await s.load();
    expect(repo.usingFallback, isTrue);
    expect(s.todayTasks, hasLength(5));
  });
}

class _Broken implements TaskRepository {
  @override
  Future<(List<TaskList>, List<Task>)> load() => Future.error(Exception('offline'));
  @override
  Future<void> upsert(Task task) async {}
  @override
  Future<void> delete(String taskId) async {}
}
