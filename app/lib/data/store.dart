import 'package:flutter/foundation.dart';

import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import 'repository.dart';

/// Satu sumber state aplikasi. Layar mendengarkan lewat ListenableBuilder.
class BeresStore extends ChangeNotifier {
  BeresStore(this.repo, {DateTime Function()? clock, this.persist}) : _clock = clock ?? DateTime.now;

  /// Menyimpan pilihan kecil (tema, onboarding) di perangkat.
  final void Function(String key, String value)? persist;

  final TaskRepository repo;
  final DateTime Function() _clock;

  BeresThemeId theme = BeresThemeId.mekar;
  bool onboarded = false;
  String userName = '';
  bool loaded = false;
  List<TaskList> lists = [];
  final List<Task> _tasks = [];

  /// Task berulang yang dicentang -> id kejadian berikutnya yang dibuat, supaya bisa dibatalkan.
  final Map<String, String> _spawned = {};

  DateTime get today => dateOnly(_clock());

  /// "Selamat Pagi, Salsa Nabila" (tanpa nama kalau belum diisi).
  String get greeting {
    final h = _clock().hour;
    final part = h >= 3 && h < 11
        ? 'Pagi'
        : h < 15 && h >= 11
        ? 'Siang'
        : h < 18 && h >= 15
        ? 'Sore'
        : 'Malam';
    final n = userName.trim();
    return n.isEmpty ? 'Selamat $part' : 'Selamat $part, $n';
  }

  void setName(String name) {
    userName = name;
    persist?.call('name', name.trim());
    notifyListeners();
  }

  Future<void> load() async {
    final (l, t) = await repo.load();
    lists = l;
    _tasks
      ..clear()
      ..addAll(t);
    loaded = true;
    notifyListeners();
  }

  void setTheme(BeresThemeId id) {
    theme = id;
    persist?.call('theme', id.name);
    notifyListeners();
  }

  void finishOnboarding() {
    onboarded = true;
    persist?.call('onboarded', 'true');
    notifyListeners();
  }

  TaskList listOf(Task t) => lists.firstWhere((l) => l.id == t.listId, orElse: () => lists.first);
  TaskList get inbox => lists.firstWhere((l) => l.isInbox, orElse: () => lists.first);
  Task? byId(String id) => _tasks.where((t) => t.id == id).firstOrNull;
  Iterable<Task> tasksIn(String listId) => _tasks.where((t) => t.listId == listId);

  /// Hari Ini: yang jatuh tempo sampai hari ini, plus yang selesai hari ini.
  List<Task> get todayTasks {
    final d = today;
    return sortForToday(_tasks.where((t) => t.done ? dateOnly(t.completedAt!) == d && t.isDueOnOrBefore(d) : t.isDueOnOrBefore(d)), d);
  }

  /// Mendatang: 7 hari setelah hari ini, dikelompokkan per tanggal.
  Map<DateTime, List<Task>> get upcoming {
    final d = today, out = <DateTime, List<Task>>{};
    for (var i = 1; i <= 7; i++) {
      final day = DateTime(d.year, d.month, d.day + i);
      final items = _tasks.where((t) => !t.done && t.dueDate != null && dateOnly(t.dueDate!) == day);
      if (items.isNotEmpty) out[day] = sortForToday(items, day);
    }
    return out;
  }

  int daysLate(Task t) => t.dueDate == null ? 0 : today.difference(dateOnly(t.dueDate!)).inDays;

  /// Centang/batal centang. Mengembalikan true kalau semua task Hari Ini jadi selesai.
  bool toggleDone(String id) {
    final t = byId(id);
    if (t == null) return false;
    if (t.done) {
      t.completedAt = null;
      final spawned = _spawned.remove(id);
      if (spawned != null) _remove(spawned);
    } else {
      t.completedAt = _clock();
      if (t.repeat.repeats && t.repeat.isValid) {
        final next = t.nextOccurrence(newId());
        _tasks.add(next);
        _spawned[id] = next.id;
        repo.upsert(next);
      }
    }
    repo.upsert(t);
    notifyListeners();
    final todays = todayTasks;
    return todays.isNotEmpty && todays.every((x) => x.done);
  }

  Task addQuick(String title) {
    final t = Task(id: newId(), listId: inbox.id, title: title.trim(), dueDate: today, sortOrder: _tasks.length);
    _tasks.add(t);
    repo.upsert(t);
    notifyListeners();
    return t;
  }

  /// Simpan perubahan pada task (setelah diedit di layar detail).
  void save(Task t) {
    repo.upsert(t);
    notifyListeners();
  }

  /// Hapus dengan kemungkinan undo: kembalikan task untuk [restore].
  Task? delete(String id) {
    final t = byId(id);
    if (t == null) return null;
    _remove(id);
    return t;
  }

  void restore(Task t) {
    _tasks.add(t);
    repo.upsert(t);
    notifyListeners();
  }

  void _remove(String id) {
    _tasks.removeWhere((t) => t.id == id);
    repo.delete(id);
    notifyListeners();
  }
}
