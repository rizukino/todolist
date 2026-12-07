import 'dart:convert';

import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/theme/copy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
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

  test('centang task berulang membuat kejadian berikutnya dengan UUID v4 valid; batal centang menghapusnya', () {
    final uuidV4 = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final laporan = store.todayTasks.firstWhere((t) => t.title.startsWith('Kirim laporan'));
    store.toggleDone(laporan.id);
    final next = store.tasksIn('kerja').where((t) => !t.done).single;
    expect(next.dueDate, DateTime(2027, 1, 5));
    expect(next.subtasks.every((s) => !s.done), isTrue);
    expect(uuidV4.hasMatch(next.id), isTrue);
    for (final s in next.subtasks) {
      expect(uuidV4.hasMatch(s.id), isTrue);
    }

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
    final t = store.addQuick('  Baca buku ');
    expect(t.title, 'Baca buku');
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
    expect(isShopping(belanja), isTrue);
    expect(belanja.subtasks, hasLength(6));
    expect(itemWords(store.todayTasks.firstWhere((t) => t.title.startsWith('Kirim'))).item, 'detail');
  });

  test('lewat tenggat dihitung dalam hari', () {
    expect(store.daysLate(store.todayTasks.first), 1);
  });

  test('mood: tersimpan per hari, ketuk lagi untuk menghapus, hari depan ditolak, data rusak dicadangkan', () {
    final saved = <String, String>{};
    final s = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => saved[k] = v)..loadExtras(moodsJson: '{"2026-12-01":2}');
    expect(s.moodOn(DateTime(2026, 12, 1, 18)), 2);
    s.setMood(now, 4);
    expect(s.moodOn(now), 4);
    expect(saved['moods_v1'], contains('"2026-12-05":4'));
    s.setMood(now, 4);
    expect(s.moodOn(now), isNull);
    s.setMood(DateTime(2026, 12, 6), 5);
    expect(s.moodOn(DateTime(2026, 12, 6)), isNull);

    final fresh = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => saved[k] = v)..loadExtras();
    expect(fresh.moods, isNotEmpty); // contoh untuk pengguna baru
    final upgraded = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => saved[k] = v)
      ..onboarded = true
      ..loadExtras();
    expect(upgraded.moods, isEmpty); // pengguna lama tidak diberi mood karangan

    final broken = <String, String>{};
    final b = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => broken[k] = v)..loadExtras(moodsJson: '{"x":');
    expect(b.moods, isEmpty);
    expect(broken['moods_v1_rusak'], '{"x":');
  });

  test('kalau Supabase gagal dibuka, pakai data di perangkat', () async {
    final repo = FallbackRepository(_Broken(), InMemoryRepository(clock: () => now));
    final s = BeresStore(repo, clock: () => now);
    await s.load();
    expect(repo.usingFallback, isTrue);
    expect(s.todayTasks, hasLength(5));
  });

  test('batal centang tugas berulang setelah aplikasi dibuka ulang tidak membuat kejadian dobel', () async {
    final laporan = store.todayTasks.firstWhere((t) => t.title.startsWith('Kirim laporan'));
    store.toggleDone(laporan.id);
    // Aplikasi dibuka ulang: catatan di memori hilang, tugasnya tetap.
    final reopened = BeresStore(_Fixed(store), clock: () => now);
    await reopened.load();
    reopened.toggleDone(laporan.id); // batal
    reopened.toggleDone(laporan.id); // centang lagi
    expect(reopened.tasksIn('kerja').where((t) => t.title == laporan.title && !t.done), hasLength(1));
  });

  test('data kebiasaan yang rusak tidak menghentikan aplikasi; cadangannya disimpan dan direset', () {
    final saved = <String, String>{};
    final s = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => saved[k] = v)..loadExtras(habitsJson: '[{"id":', focusJson: 'x');
    expect(s.habits, isEmpty);
    expect(s.focus, isEmpty);
    expect(saved['habits_v1_rusak'], '[{"id":');
    expect(saved['focus_v1_rusak'], 'x');
    expect(saved['focus_v1'], '[]');
  });

  test('hapus kebiasaan bisa dibatalkan di posisi semula', () {
    store.loadExtras();
    expect(store.habits, isEmpty, reason: 'tanpa kebiasaan contoh');
    for (final n in ['Baca 10 halaman', 'Olahraga 30 menit', 'Ngaji 1 halaman']) {
      store.addHabit(n, 0);
    }
    final h = store.habits[1];
    final at = store.removeHabit(h.id);
    store.restoreHabit(h, at);
    expect(store.habits[1].id, h.id);
  });

  test('kebiasaan contoh lama dibuang sekali; kebiasaan Badan tercentang sendiri dan ditawarkan', () {
    final now = DateTime(2026, 12, 7, 10);
    final saved = <String, String>{};
    String day(int back) => now.subtract(Duration(days: back)).toIso8601String().substring(0, 10);
    final samples = [
      for (final n in ['Minum 8 gelas air', 'Olahraga 30 menit', 'Baca 10 halaman', 'Tidur sebelum jam 11'])
        {
          'id': n,
          'name': n,
          'icon': 0,
          'done': [day(1), day(2)],
        },
    ];
    final s = BeresStore(InMemoryRepository(), clock: () => now, persist: (k, v) => saved[k] = v)
      ..loadExtras(habitsClean: false, habitsJson: jsonEncode(samples));
    expect(s.habits, isEmpty);
    expect(saved['habits_clean'], 'true');
    // Sudah dibersihkan: kebiasaan yang sama yang dibuat sendiri tetap ada.
    final again = BeresStore(InMemoryRepository(), clock: () => now)..loadExtras(habitsJson: jsonEncode(samples));
    expect(again.habits, hasLength(4));

    for (var i = 0; i < 5; i++) {
      s.updateBody(now.subtract(Duration(days: i)), (b) => b.water = 8);
    }
    expect(s.habitOffers.map((o) => o.auto), ['water8']);
    s.addHabit('Minum 8 gelas air', 0);
    final h = s.habits.single;
    expect(h.auto, 'water8');
    expect(h.streak(s.today), 5);
    expect(s.toggleHabit(h.id), isFalse, reason: 'tercentang dari Badan, tidak dibatalkan dari sini');
    expect(s.habitOffers, isEmpty);
  });

  test('gaya bahasa dipilih terpisah dari tema; tema hanya tampilan', () {
    final saved = <String, String>{};
    final s = BeresStore(InMemoryRepository(), persist: (k, v) => saved[k] = v)..chooseTheme(BeresThemeId.mekar);
    s.setTheme(BeresThemeId.tangguh);
    expect(s.voice, BeresThemeId.mekar);
    expect(saved, containsPair('gender', 'mekar'));
    final k = buildTheme(s.theme, voice: s.voice).extension<BeresTokens>()!;
    expect(k.id, BeresThemeId.tangguh);
    expect(BeresCopy.of(k.voice).addHint, 'Tambah sesuatu buat hari ini');
  });
}

/// Repository yang memuat ulang isi store lain (seperti membuka aplikasi lagi).
class _Fixed implements TaskRepository {
  @override
  Future<void> saveList(TaskList list, int order) async {}

  @override
  Future<void> deleteList(String listId) async {}

  _Fixed(this.from);
  final BeresStore from;
  @override
  Future<(List<TaskList>, List<Task>)> load() async => (from.lists, [for (final l in from.lists) ...from.tasksIn(l.id)]);
  @override
  Future<void> upsert(Task task) async {}
  @override
  Future<void> delete(String taskId) async {}
}

class _Broken implements TaskRepository {
  @override
  Future<void> saveList(TaskList list, int order) async {}

  @override
  Future<void> deleteList(String listId) async {}

  @override
  Future<(List<TaskList>, List<Task>)> load() => Future.error(Exception('offline'));
  @override
  Future<void> upsert(Task task) async {}
  @override
  Future<void> delete(String taskId) async {}
}
