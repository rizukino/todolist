import 'package:flutter/foundation.dart';

import 'dart:convert';

import '../domain/habit.dart';
import '../domain/quick_parse.dart';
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
  final List<Habit> habits = [];
  final List<FocusSession> focus = [];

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

  /// Tambah cepat dari satu kalimat: "bayar listrik tiap tgl 20 jam 7 malam #rumah".
  Task addQuick(String text, {DateTime? day}) {
    final p = parseQuick(text, _clock());
    final list = p.listName == null ? null : lists.where((l) => l.name.toLowerCase() == p.listName!.toLowerCase()).firstOrNull;
    final t = Task(
      id: newId(),
      listId: (list ?? inbox).id,
      title: p.title.isEmpty ? text.trim() : p.title,
      dueDate: p.dueDate ?? (day == null ? today : dateOnly(day)),
      dueMinutes: p.minutes,
      repeat: p.repeat,
      priority: p.priority ?? Priority.medium,
      sortOrder: _tasks.length,
    );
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

  // ---------- Kalender & statistik ----------

  /// Semua tugas yang jatuh tempo pada [day] (belum atau sudah selesai).
  List<Task> tasksOn(DateTime day) => sortForToday(_tasks.where((t) => t.dueDate != null && dateOnly(t.dueDate!) == dateOnly(day)), dateOnly(day));

  bool hasOpenTasksOn(DateTime day) => _tasks.any((t) => !t.done && t.dueDate != null && dateOnly(t.dueDate!) == dateOnly(day));

  int doneOn(DateTime day) => _tasks.where((t) => t.completedAt != null && dateOnly(t.completedAt!) == dateOnly(day)).length;

  int focusMinutesOn(DateTime day) => focus.where((f) => dateOnly(f.end) == dateOnly(day)).fold(0, (a, f) => a + f.minutes);

  /// 7 hari terakhir sampai hari ini, paling lama dulu.
  List<DateTime> get last7 => [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];

  List<Task> get openTasks => sortForToday(_tasks.where((t) => !t.done), today);

  // ---------- Kebiasaan ----------

  /// Dipanggil sekali saat aplikasi dibuka, dengan isi yang tersimpan (null = belum pernah).
  void loadExtras({String? habitsJson, String? focusJson}) {
    habits.clear();
    if (habitsJson == null) {
      habits.addAll(_sampleHabits());
      _saveHabits();
    } else {
      habits.addAll([for (final m in jsonDecode(habitsJson) as List) Habit.fromJson(m as Map<String, dynamic>)]);
    }
    focus
      ..clear()
      ..addAll([
        if (focusJson != null)
          for (final m in jsonDecode(focusJson) as List) FocusSession.fromJson(m as Map<String, dynamic>),
      ]);
  }

  List<Habit> _sampleHabits() {
    final d = today;
    Set<DateTime> days(List<int> back) => {for (final b in back) d.subtract(Duration(days: b))};
    return [
      Habit(id: newId(), name: 'Minum 8 gelas air', icon: 0, done: days([1, 2, 3, 4, 5, 6, 8, 9])),
      Habit(id: newId(), name: 'Olahraga 30 menit', icon: 1, done: days([1, 3, 5, 8])),
      Habit(id: newId(), name: 'Baca 10 halaman', icon: 2, done: days([0, 1, 2])),
      Habit(id: newId(), name: 'Tidur sebelum jam 11', icon: 3, done: days([2, 3])),
    ];
  }

  void _saveHabits() => persist?.call('habits_v1', jsonEncode([for (final h in habits) h.toJson()]));

  void toggleHabit(String id, [DateTime? day]) {
    final h = habits.firstWhere((h) => h.id == id), d = dateOnly(day ?? today);
    h.done.contains(d) ? h.done.remove(d) : h.done.add(d);
    _saveHabits();
    notifyListeners();
  }

  void addHabit(String name, int icon) {
    habits.add(Habit(id: newId(), name: name.trim(), icon: icon));
    _saveHabits();
    notifyListeners();
  }

  void removeHabit(String id) {
    habits.removeWhere((h) => h.id == id);
    _saveHabits();
    notifyListeners();
  }

  // ---------- Fokus ----------

  void addFocus(int minutes, {String? taskTitle}) {
    focus.add(FocusSession(end: _clock(), minutes: minutes, taskTitle: taskTitle));
    persist?.call('focus_v1', jsonEncode([for (final f in focus) f.toJson()]));
    notifyListeners();
  }
}
