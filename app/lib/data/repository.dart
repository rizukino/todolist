import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/recurrence.dart';
import '../domain/task.dart';

final _rng = Random.secure();

/// UUID v4 untuk kolom `uuid` di Postgres.
String newId() {
  final b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Id tetap untuk contoh tugas, supaya contoh bisa diperbarui di perangkat yang sudah menyimpannya.
String _seedId(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

abstract class TaskRepository {
  Future<(List<TaskList>, List<Task>)> load();
  Future<void> upsert(Task task);
  Future<void> delete(String taskId);
}

/// Dipakai saat Supabase belum dikonfigurasi, dan untuk tes. Berisi contoh dari mockup.
class InMemoryRepository implements TaskRepository {
  InMemoryRepository({this.seed = true, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final bool seed;
  final DateTime Function() _clock;

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    const lists = [
      TaskList(id: 'inbox', name: 'Inbox', color: ListColor.muted, isInbox: true),
      TaskList(id: 'kerja', name: 'Kerja', color: ListColor.primary),
      TaskList(id: 'rumah', name: 'Rumah', color: ListColor.accent),
      TaskList(id: 'keluarga', name: 'Keluarga', color: ListColor.tertiary),
      TaskList(id: 'urusan', name: 'Urusan', color: ListColor.muted),
    ];
    if (!seed) return (lists, <Task>[]);
    final now = _clock(), today = dateOnly(now);
    return (
      lists,
      [
        Task(id: _seedId(1), listId: 'urusan', title: 'Perpanjang SIM', dueDate: today.subtract(const Duration(days: 1))),
        Task(
          id: _seedId(2),
          listId: 'kerja',
          title: 'Kirim laporan bulanan ke Bu Rina',
          priority: Priority.high,
          dueDate: today,
          dueMinutes: 10 * 60,
          reminders: {ReminderOffset.min30},
          repeat: RepeatRule.monthly({today.day}),
          notes: 'Pakai template laporan Q4. Rekap lembur minta ke Mas Dimas di HR.',
          subtasks: [
            Subtask(id: newId(), title: 'Tarik data penjualan', done: true),
            Subtask(id: newId(), title: 'Rekap lembur tim', done: true),
            Subtask(id: newId(), title: 'Buat grafik ringkasan'),
            Subtask(id: newId(), title: 'Kirim email ke Bu Rina'),
          ],
        ),
        Task(id: _seedId(3), listId: 'keluarga', title: 'Jemput Malik les piano', dueDate: today, dueMinutes: 16 * 60 + 30),
        Task(
          id: _seedId(4),
          listId: 'rumah',
          title: 'Belanja mingguan',
          dueDate: today,
          budget: 400000,
          subtasks: [
            for (final (i, (b, p)) in [
              ('Beras 5 kg', 78000),
              ('Telur 1 kg', 29000),
              ('Minyak goreng 2 L', 38000),
              ('Sayur bayam', 6000),
              ('Susu UHT 1 L', 21000),
              ('Sabun cuci piring', 15000),
            ].indexed)
              Subtask(id: _seedId(100 + i), title: b, price: p),
          ],
        ),
        Task(
          id: _seedId(5),
          listId: 'keluarga',
          title: 'Ambil rapor Miqdad',
          dueDate: today.add(const Duration(days: 1)),
          dueMinutes: 9 * 60,
          reminders: {ReminderOffset.hour1},
        ),
        Task(id: _seedId(6), listId: 'rumah', title: 'Bayar listrik', dueDate: today, repeat: RepeatRule.monthly({today.day}), completedAt: now),
      ],
    );
  }

  @override
  Future<void> upsert(Task task) async {}

  @override
  Future<void> delete(String taskId) async {}
}

/// Menyimpan ke Supabase (lihat supabase/migrations). RLS membatasi baris ke pemiliknya.
class SupabaseRepository implements TaskRepository {
  SupabaseRepository(this.client);
  final SupabaseClient client;

  String get _uid => client.auth.currentUser!.id;

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    final listRows = await client.from('lists').select().isFilter('archived_at', null).order('sort_order');
    var lists = [
      for (final r in listRows)
        TaskList(
          id: r['id'] as String,
          name: r['name'] as String,
          color: ListColor.values.byName(r['color'] as String? ?? 'primary'),
          isInbox: r['is_inbox'] as bool? ?? false,
        ),
    ];
    if (lists.isEmpty) {
      final inbox = TaskList(id: newId(), name: 'Inbox', color: ListColor.muted, isInbox: true);
      await client.from('lists').insert({'id': inbox.id, 'owner_id': _uid, 'name': inbox.name, 'color': 'muted', 'is_inbox': true});
      lists = [inbox];
    }
    final rows = await client.from('tasks').select('*, subtasks(*)').isFilter('deleted_at', null);
    return (lists, [for (final r in rows) _fromRow(r)]);
  }

  /// False kalau migrasi kolom harga/budget belum dijalankan di Supabase.
  bool _hasPriceColumns = true;

  /// Simpanan per task dijalankan berurutan; kalau tidak, hapus+tulis barang dari simpanan
  /// yang bertabrakan bisa saling menimpa.
  final Map<String, Future<void>> _queue = {};

  Future<void> _serial(String id, Future<void> Function() job) {
    final next = (_queue[id] ?? Future.value()).catchError((_) {}).then((_) => job());
    _queue[id] = next;
    return next.whenComplete(() {
      if (identical(_queue[id], next)) _queue.remove(id);
    });
  }

  @override
  Future<void> upsert(Task t) {
    final snapshot = taskFromJson(taskToJson(t)); // isi saat dipanggil, bukan saat giliran tiba
    return _serial(t.id, () async {
      try {
        await _upsert(snapshot, withPrices: _hasPriceColumns);
      } on PostgrestException catch (e) {
        if (!_hasPriceColumns || e.code != 'PGRST204') rethrow;
        _hasPriceColumns = false;
        await _upsert(snapshot, withPrices: false);
      }
    });
  }

  Future<void> _upsert(Task t, {required bool withPrices}) async {
    await client.from('tasks').upsert({
      if (withPrices) 'budget': t.budget,
      'id': t.id,
      'owner_id': _uid,
      'list_id': t.listId,
      'title': t.title,
      'notes': t.notes,
      'priority': t.priority.index,
      'due_date': t.dueDate?.toIso8601String().substring(0, 10),
      'due_minutes': t.dueMinutes,
      'reminders': [for (final r in t.reminders) r.name],
      'recurrence_rule': t.repeat.toRRule(),
      'completed_at': t.completedAt?.toUtc().toIso8601String(),
      'sort_order': t.sortOrder,
      'deleted_at': null,
    });
    // Tulis barang lewat id-nya dulu, baru hapus yang sudah tidak ada. Kalau langkah kedua gagal,
    // tidak ada barang yang hilang.
    if (t.subtasks.isNotEmpty) {
      await client.from('subtasks').upsert([
        for (final (i, s) in t.subtasks.indexed)
          {'id': s.id, 'task_id': t.id, 'owner_id': _uid, 'title': s.title, 'is_done': s.done, 'sort_order': i, if (withPrices) 'price': s.price},
      ]);
    }
    final gone = client.from('subtasks').delete().eq('task_id', t.id);
    await (t.subtasks.isEmpty ? gone : gone.not('id', 'in', '(${t.subtasks.map((s) => s.id).join(',')})'));
  }

  @override
  Future<void> delete(String taskId) =>
      _serial(taskId, () => client.from('tasks').update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', taskId));

  Task _fromRow(Map<String, dynamic> r) {
    final subs = (r['subtasks'] as List? ?? [])..sort((a, b) => (a['sort_order'] as int).compareTo(b['sort_order'] as int));
    return Task(
      id: r['id'] as String,
      listId: r['list_id'] as String,
      title: r['title'] as String,
      notes: r['notes'] as String? ?? '',
      priority: Priority.values[r['priority'] as int? ?? 1],
      dueDate: r['due_date'] == null ? null : DateTime.parse(r['due_date'] as String),
      dueMinutes: r['due_minutes'] as int?,
      reminders: {for (final n in (r['reminders'] as List? ?? [])) ReminderOffset.values.byName(n as String)},
      repeat: RepeatRule.fromRRule(r['recurrence_rule'] as String?),
      completedAt: r['completed_at'] == null ? null : DateTime.parse(r['completed_at'] as String).toLocal(),
      sortOrder: r['sort_order'] as int? ?? 0,
      budget: (r['budget'] as num?)?.toInt(),
      subtasks: [
        for (final s in subs)
          Subtask(id: s['id'] as String, title: s['title'] as String, done: s['is_done'] as bool? ?? false, price: (s['price'] as num?)?.toInt()),
      ],
    );
  }
}

/// Menyimpan semua data di perangkat (tanpa akun). Dipakai saat Supabase belum dikonfigurasi.
/// Saat pertama dibuka, diisi contoh task supaya fiturnya langsung terlihat.
class LocalRepository implements TaskRepository {
  LocalRepository(this.prefs);
  final SharedPreferencesAsync prefs;
  final Map<String, Task> _tasks = {};
  static const _key = 'tasks_v1';

  /// Naikkan setiap kali contoh tugas diubah. Perangkat yang sudah menyimpan contoh versi lama
  /// ikut diperbarui saat dibuka; contoh yang sudah diubah atau dihapus pengguna tidak disentuh.
  static const seedVersion = 4;

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    final (lists, seed) = await InMemoryRepository().load();
    var raw = await prefs.getString(_key);
    List<Task>? saved;
    if (raw != null) {
      try {
        saved = [for (final m in jsonDecode(raw) as List) taskFromJson(m as Map<String, dynamic>)];
      } catch (_) {
        // Isi rusak: simpan cadangannya dan mulai lagi, supaya perubahan berikutnya tetap tersimpan.
        await prefs.setString('${_key}_rusak', raw);
        raw = null;
      }
    }
    var tasks = saved ?? [...seed];
    final stored = int.tryParse(await prefs.getString('seed_v') ?? '') ?? 1;
    if (raw != null && stored < seedVersion) tasks = refreshSeed(tasks, seed, await prefs.getString('seed_snapshot'));
    _tasks
      ..clear()
      ..addEntries(tasks.map((t) => MapEntry(t.id, t)));
    if (raw == null || stored < seedVersion) {
      await _flush();
      await prefs.setString('seed_snapshot', jsonEncode([for (final t in seed) taskToJson(t)]));
      await prefs.setString('seed_v', '$seedVersion');
    }
    return (lists, tasks);
  }

  /// Ganti contoh lama dengan versi terbaru. [snapshot] = contoh seperti yang dulu disimpan.
  static List<Task> refreshSeed(List<Task> tasks, List<Task> seed, String? snapshot) {
    String sig(Task t) => jsonEncode(taskToJson(t));
    final out = [...tasks];
    if (snapshot == null) {
      // Data dari sebelum contoh punya id tetap: kenali contoh lewat judulnya (termasuk judul lama).
      const renamed = {'Jemput Alya les piano': 'Jemput Malik les piano'};
      const addedLater = {'Ambil rapor Miqdad'};
      for (final (i, t) in out.indexed) {
        final title = renamed[t.title] ?? t.title;
        final s = seed.where((s) => s.title == title).firstOrNull;
        if (s == null || out.any((o) => o.id == s.id)) continue;
        out[i] = taskFromJson({...taskToJson(t), 'id': s.id, 'title': title});
      }
      for (final s in seed) {
        if (addedLater.contains(s.title) && !out.any((o) => o.id == s.id)) out.add(s);
      }
      return out;
    }
    final before = {for (final m in jsonDecode(snapshot) as List) (m as Map)['id'] as String: jsonEncode(m)};
    for (final s in seed) {
      final i = out.indexWhere((o) => o.id == s.id);
      if (i < 0) {
        if (!before.containsKey(s.id)) out.add(s); // contoh baru; yang dihapus pengguna tetap terhapus
      } else if (before[s.id] == sig(out[i])) {
        out[i] = s; // belum diubah pengguna -> versi terbaru
      }
    }
    return out;
  }

  @override
  Future<void> upsert(Task task) async {
    _tasks[task.id] = task;
    await _flush();
  }

  @override
  Future<void> delete(String taskId) async {
    _tasks.remove(taskId);
    await _flush();
  }

  Future<void> _flush() => prefs.setString(_key, jsonEncode([for (final t in _tasks.values) taskToJson(t)]));
}

Map<String, dynamic> taskToJson(Task t) => {
  'id': t.id,
  'list': t.listId,
  'title': t.title,
  'notes': t.notes,
  'priority': t.priority.index,
  'due': t.dueDate?.toIso8601String(),
  'minutes': t.dueMinutes,
  'reminders': [for (final r in t.reminders) r.name],
  'rrule': t.repeat.toRRule(),
  'completed': t.completedAt?.toIso8601String(),
  'order': t.sortOrder,
  'steps': [
    for (final s in t.subtasks) {'id': s.id, 'title': s.title, 'done': s.done, 'price': s.price},
  ],
  'budget': t.budget,
};

Task taskFromJson(Map<String, dynamic> m) => Task(
  id: m['id'] as String,
  listId: m['list'] as String,
  title: m['title'] as String,
  notes: m['notes'] as String? ?? '',
  priority: Priority.values[m['priority'] as int? ?? 1],
  dueDate: m['due'] == null ? null : DateTime.parse(m['due'] as String),
  dueMinutes: m['minutes'] as int?,
  reminders: {for (final n in (m['reminders'] as List? ?? [])) ReminderOffset.values.byName(n as String)},
  repeat: RepeatRule.fromRRule(m['rrule'] as String?),
  completedAt: m['completed'] == null ? null : DateTime.parse(m['completed'] as String),
  sortOrder: m['order'] as int? ?? 0,
  subtasks: [
    for (final s in (m['steps'] as List? ?? []))
      Subtask(id: s['id'] as String, title: s['title'] as String, done: s['done'] as bool? ?? false, price: s['price'] as int?),
  ],
  budget: m['budget'] as int?,
);

/// Pakai [primary] (Supabase); kalau gagal tersambung saat dibuka (misal offline),
/// pindah ke [fallback] di perangkat supaya aplikasi tetap bisa dipakai.
class FallbackRepository implements TaskRepository {
  FallbackRepository(this.primary, this.fallback, {this.timeout = const Duration(seconds: 10)});
  final TaskRepository primary, fallback;
  final Duration timeout;
  late TaskRepository _active = primary;

  bool get usingFallback => identical(_active, fallback);

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    try {
      return await primary.load().timeout(timeout);
    } catch (_) {
      _active = fallback;
      return fallback.load();
    }
  }

  @override
  Future<void> upsert(Task task) => _active.upsert(task);

  @override
  Future<void> delete(String taskId) => _active.delete(taskId);
}

/// Supabase dengan salinan di perangkat. Setiap perubahan langsung ditulis ke salinan, lalu
/// dikirim ke Supabase; yang gagal terkirim (misal sinyal hilang) diantre dan dikirim ulang
/// saat aplikasi dibuka lagi atau saat perubahan berikutnya berhasil. Kalau Supabase tidak
/// bisa dibuka, aplikasi memakai salinan terakhir, bukan data contoh.
class SyncedRepository implements TaskRepository {
  SyncedRepository(this.cloud, this.prefs, {this.timeout = const Duration(seconds: 10)});
  final TaskRepository cloud;
  final SharedPreferencesAsync prefs;
  final Duration timeout;

  static const _cacheKey = 'cloud_cache_v1', _pendingKey = 'cloud_pending_v1';
  List<TaskList> _lists = [];
  final Map<String, Task> _tasks = {};

  /// id task -> perubahan terakhir yang belum sampai: task (upsert) atau null (hapus).
  final Map<String, Task?> _pending = {};
  bool offline = false;

  @override
  Future<(List<TaskList>, List<Task>)> load() async {
    await _readLocal();
    try {
      await _flushPending().timeout(timeout);
      final (lists, tasks) = await cloud.load().timeout(timeout);
      offline = false;
      _lists = lists;
      _tasks
        ..clear()
        ..addEntries(tasks.map((t) => MapEntry(t.id, t)));
      // Yang masih tertahan di antrean tetap menang atas isi Supabase.
      _pending.forEach((id, t) => t == null ? _tasks.remove(id) : _tasks[id] = t);
      await _saveCache();
    } catch (_) {
      offline = true;
      if (_lists.isEmpty) _lists = const [TaskList(id: 'inbox', name: 'Inbox', color: ListColor.muted, isInbox: true)];
    }
    return (_lists, _tasks.values.toList());
  }

  @override
  Future<void> upsert(Task task) => _write(task.id, taskFromJson(taskToJson(task)));

  @override
  Future<void> delete(String taskId) => _write(taskId, null);

  Future<void> _write(String id, Task? t) async {
    t == null ? _tasks.remove(id) : _tasks[id] = t;
    _pending[id] = t;
    await _saveCache();
    try {
      await _flushPending();
      offline = false;
    } catch (_) {
      offline = true; // tetap di antrean, dikirim lagi nanti
    }
  }

  Future<void> _flushPending() async {
    for (final id in [..._pending.keys]) {
      final t = _pending[id];
      try {
        await (t == null ? cloud.delete(id) : cloud.upsert(t));
      } on PostgrestException {
        // Ditolak server (bukan masalah sinyal): mengulang tidak akan berhasil, jangan menahan antrean.
      }
      if (identical(_pending[id], t)) _pending.remove(id);
    }
    await _savePending();
  }

  Future<void> _readLocal() async {
    try {
      final raw = await prefs.getString(_cacheKey);
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        _lists = [for (final l in m['lists'] as List) _listFromJson(l as Map<String, dynamic>)];
        _tasks
          ..clear()
          ..addEntries([for (final t in m['tasks'] as List) taskFromJson(t as Map<String, dynamic>)].map((t) => MapEntry(t.id, t)));
      }
      final pending = await prefs.getString(_pendingKey);
      if (pending != null) {
        for (final e in (jsonDecode(pending) as Map<String, dynamic>).entries) {
          _pending[e.key] = e.value == null ? null : taskFromJson(e.value as Map<String, dynamic>);
        }
      }
    } catch (_) {
      // Salinan rusak: abaikan, Supabase tetap sumber utama.
    }
  }

  Future<void> _saveCache() => prefs
      .setString(
        _cacheKey,
        jsonEncode({
          'lists': [for (final l in _lists) _listToJson(l)],
          'tasks': [for (final t in _tasks.values) taskToJson(t)],
        }),
      )
      .then((_) => _savePending())
      .catchError((_) {});

  Future<void> _savePending() =>
      prefs.setString(_pendingKey, jsonEncode({for (final e in _pending.entries) e.key: e.value == null ? null : taskToJson(e.value!)})).catchError((_) {});

  static Map<String, dynamic> _listToJson(TaskList l) => {'id': l.id, 'name': l.name, 'color': l.color.name, 'inbox': l.isInbox};
  static TaskList _listFromJson(Map<String, dynamic> m) =>
      TaskList(id: m['id'] as String, name: m['name'] as String, color: ListColor.values.byName(m['color'] as String), isInbox: m['inbox'] as bool? ?? false);
}
