import 'recurrence.dart';

enum Priority { low, medium, high }

class Subtask {
  Subtask({required this.id, required this.title, this.done = false, this.price});
  final String id;
  String title;
  bool done;

  /// Harga dalam rupiah (untuk daftar belanja).
  int? price;
}

class TaskList {
  const TaskList({required this.id, required this.name, this.color = ListColor.primary, this.isInbox = false});
  final String id;
  final String name;
  final ListColor color;
  final bool isInbox;
}

/// Warna list mengikuti peran warna tema, bukan hex tetap.
enum ListColor { primary, accent, tertiary, muted }

class Task {
  Task({
    required this.id,
    required this.listId,
    required this.title,
    this.notes = '',
    this.priority = Priority.medium,
    this.dueDate,
    this.dueMinutes,
    Set<ReminderOffset>? reminders,
    this.repeat = const RepeatRule.none(),
    this.completedAt,
    List<Subtask>? subtasks,
    this.sortOrder = 0,
    this.budget,
  }) : reminders = reminders ?? {},
       subtasks = subtasks ?? [];

  /// Batas belanja dalam rupiah (opsional).
  int? budget;

  final String id;
  String listId;
  String title;
  String notes;
  Priority priority;
  DateTime? dueDate;

  /// Jam tenggat dalam menit sejak 00.00; null kalau tanpa jam.
  int? dueMinutes;
  Set<ReminderOffset> reminders;
  RepeatRule repeat;
  DateTime? completedAt;
  List<Subtask> subtasks;
  int sortOrder;

  bool get done => completedAt != null;
  int get stepsDone => subtasks.where((s) => s.done).length;

  bool isOverdue(DateTime today) => !done && dueDate != null && dateOnly(dueDate!).isBefore(dateOnly(today));

  bool isDueOnOrBefore(DateTime day) => dueDate != null && !dateOnly(dueDate!).isAfter(dateOnly(day));

  /// Waktu-waktu notifikasi lokal yang perlu dijadwalkan.
  List<DateTime> reminderTimes() {
    if (dueDate == null || done) return const [];
    final due = dateOnly(dueDate!).add(Duration(minutes: dueMinutes ?? 9 * 60));
    return [for (final r in reminders) due.subtract(r.before)]..sort();
  }

  /// Salinan untuk kejadian berikutnya dari task berulang (langkah direset).
  Task nextOccurrence(String Function() makeId) {
    final next = repeat.nextAfter(dueDate ?? DateTime.now());
    return Task(
      id: makeId(),
      listId: listId,
      title: title,
      notes: notes,
      priority: priority,
      dueDate: next,
      dueMinutes: dueMinutes,
      reminders: {...reminders},
      repeat: repeat,
      subtasks: [for (final s in subtasks) Subtask(id: makeId(), title: s.title, price: s.price)],
      budget: budget,
      sortOrder: sortOrder,
    );
  }
}

/// Urutan layar Hari Ini: lewat tenggat, lalu prioritas, lalu jam; yang selesai di bawah.
List<Task> sortForToday(Iterable<Task> tasks, DateTime today) {
  final list = tasks.toList();
  int rank(Task t) => t.done ? 2 : (t.isOverdue(today) ? 0 : 1);
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    final p = b.priority.index.compareTo(a.priority.index);
    if (p != 0) return p;
    final ta = a.dueMinutes ?? 24 * 60, tb = b.dueMinutes ?? 24 * 60;
    if (ta != tb) return ta.compareTo(tb);
    return a.sortOrder.compareTo(b.sortOrder);
  });
  return list;
}

/// Isi daftar di dalam task disebut "detail": bisa rincian kegiatan, bisa barang yang dibeli.
({String list, String item}) itemWords(Task t) => (list: 'Detail', item: 'detail');

/// Tugas belanja: detailnya boleh berharga ("Gula 1 kg 18rb") dan totalnya ditampilkan.
bool isShopping(Task t) => RegExp(r'belanja|beli|pasar|grocer', caseSensitive: false).hasMatch(t.title);

/// Total harga barang yang sudah diberi harga.
int shoppingTotal(Task t) => t.subtasks.fold(0, (a, s) => a + (s.price ?? 0));
