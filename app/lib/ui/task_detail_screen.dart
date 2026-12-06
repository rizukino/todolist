import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../data/store.dart';
import '../domain/quick_parse.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import 'celebration.dart';
import 'repeat_screen.dart';
import 'widgets.dart';

/// Semua isi satu task: jadwal, pengingat, pengulangan, list, prioritas, daftar belanja/kegiatan, catatan.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key, required this.store, required this.taskId});
  final BeresStore store;
  final String taskId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  Task? _cached;
  late final TextEditingController _title;
  late final TextEditingController _notes;
  final _step = TextEditingController();

  /// Ketikan di judul dan catatan disimpan setelah jeda singkat, bukan setiap huruf.
  Timer? _typing;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _cached = widget.store.byId(widget.taskId);
    _title = TextEditingController(text: _cached?.title ?? '');
    _notes = TextEditingController(text: _cached?.notes ?? '');
  }

  void _saveSoon() {
    if (_deleted) return;
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 600), _save);
  }

  @override
  void dispose() {
    if (!_deleted && (_typing?.isActive ?? false)) {
      // Ketikan terakhir belum tersimpan: simpan setelah layar ditutup (pohon widget sedang dikunci).
      _typing!.cancel();
      final task = widget.store.byId(widget.taskId);
      if (task != null) {
        task
          ..title = _title.text.trim().isEmpty ? task.title : _title.text.trim()
          ..notes = _notes.text;
        final store = widget.store;
        scheduleMicrotask(() => store.save(task));
      }
    } else {
      _typing?.cancel();
    }
    _title.dispose();
    _notes.dispose();
    _step.dispose();
    super.dispose();
  }

  void _save() {
    _typing?.cancel();
    if (_deleted) return;
    final t = widget.store.byId(widget.taskId);
    if (t == null) return;
    t
      ..title = _title.text.trim().isEmpty ? t.title : _title.text.trim()
      ..notes = _notes.text;
    widget.store.save(t);
    if (mounted) setState(() {});
  }

  Future<void> _pickDate(Task t) async {
    final today = widget.store.today;
    final d = await showDatePicker(
      context: context,
      initialDate: t.dueDate ?? today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365 * 3)),
      helpText: 'Tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (d == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (t.dueMinutes ?? 540) ~/ 60, minute: (t.dueMinutes ?? 540) % 60),
      helpText: 'Jam (opsional)',
      cancelText: 'Tanpa jam',
      confirmText: 'Pilih',
    );
    t
      ..dueDate = d
      ..dueMinutes = time == null ? null : time.hour * 60 + time.minute;
    _save();
  }

  void _pickList(Task t) {
    final k = BeresTokens.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: k.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final l in widget.store.lists)
              ListTile(
                title: ListDot(
                  color: k.listColor(l.color),
                  name: l.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: l.id == t.listId ? Icon(Icons.check_rounded, color: k.primary) : null,
                onTap: () {
                  t.listId = l.id;
                  _save();
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _delete() {
    _typing?.cancel();
    _deleted = true;
    final store = widget.store, messenger = ScaffoldMessenger.of(context);
    final removed = store.delete(widget.taskId);
    Navigator.pop(context);
    if (removed == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${removed.title}" dihapus'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: 'Batalkan', onPressed: () => store.restore(removed)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final t = widget.store.byId(widget.taskId) ?? (_deleted ? _cached : null);
    if (t == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: k.bg,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Tutup', onPressed: () => Navigator.pop(context)),
        ),
      );
    }
    _cached = t;
    final list = widget.store.listOf(t);
    final when = t.dueDate == null
        ? 'Tanpa tanggal'
        : '${dateOnly(t.dueDate!) == widget.store.today ? 'Hari ini' : formatTanggal(t.dueDate!)}${t.dueMinutes == null ? '' : ', ${formatJam(t.dueMinutes!)}'}';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: k.bg,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Tutup', onPressed: () => Navigator.pop(context)),
        actions: [IconButton(icon: const Icon(Icons.delete_outline_rounded), tooltip: 'Hapus task', onPressed: _delete)],
      ),
      body: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 0, 16, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BeresCheck(
                  value: t.done,
                  label: 'Tandai selesai',
                  onChanged: (pos) {
                    final was = t.done, all = widget.store.toggleDone(t.id);
                    if (!was) CelebrationLayer.of(context).burst(pos, big: all);
                    setState(() {});
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: _title,
                    maxLines: null,
                    inputFormatters: [LengthLimitingTextInputFormatter(500)],
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, height: 1.25, decoration: t.done ? TextDecoration.lineThrough : null),
                    decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.only(top: 9)),
                    onChanged: (_) => _saveSoon(),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  BeresCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _Prop(icon: Icons.calendar_today_outlined, label: 'Tanggal', value: when, onTap: () => _pickDate(t), first: true),
                        _Prop(
                          icon: Icons.notifications_none_rounded,
                          label: 'Pengingat',
                          value: describeReminders(t.reminders, capital: true),
                          onTap: () => _openRepeat(t),
                        ),
                        _Prop(icon: Icons.repeat_rounded, label: 'Ulangi', value: t.repeat.describe(), onTap: () => _openRepeat(t)),
                        _Prop(
                          icon: Icons.format_list_bulleted_rounded,
                          label: 'List',
                          valueWidget: ListDot(
                            color: k.listColor(list.color),
                            name: list.name,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          onTap: () => _pickList(t),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel('Prioritas'),
                  Segmented<Priority>(
                    values: Priority.values,
                    labels: const ['Rendah', 'Sedang', 'Tinggi'],
                    selected: t.priority,
                    onChanged: (p) {
                      t.priority = p;
                      _save();
                    },
                  ),
                  const SizedBox(height: 18),
                  SectionLabel(itemWords(t).list, trailing: t.subtasks.isEmpty ? null : '${t.stepsDone} dari ${t.subtasks.length}'),
                  BeresCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, s) in t.subtasks.indexed)
                          Container(
                            decoration: BoxDecoration(
                              border: i == 0 ? null : Border(top: BorderSide(color: k.line)),
                            ),
                            child: Row(
                              children: [
                                BeresCheck(
                                  size: 20,
                                  value: s.done,
                                  label: s.title,
                                  onChanged: (pos) {
                                    s.done = !s.done;
                                    if (s.done) CelebrationLayer.of(context).burst(pos, small: true);
                                    _save();
                                  },
                                ),
                                Expanded(
                                  child: Text(
                                    s.title,
                                    style: TextStyle(fontSize: 14, color: s.done ? k.muted : k.ink, decoration: s.done ? TextDecoration.lineThrough : null),
                                  ),
                                ),
                                if (isShopping(t))
                                  TextButton(
                                    onPressed: () => _askAmount(context, s.title, s.price, (v) {
                                      s.price = v;
                                      _save();
                                    }),
                                    style: TextButton.styleFrom(foregroundColor: s.price == null ? k.muted : k.ink, minimumSize: const Size(44, 40)),
                                    child: Text(
                                      s.price == null ? '+ harga' : rupiah(s.price!),
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                                    ),
                                  ),
                                IconButton(
                                  icon: Icon(Icons.close_rounded, size: 18, color: k.muted),
                                  tooltip: 'Hapus ${itemWords(t).item}',
                                  onPressed: () {
                                    t.subtasks.remove(s);
                                    _save();
                                  },
                                ),
                              ],
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            border: t.subtasks.isEmpty ? null : Border(top: BorderSide(color: k.line)),
                          ),
                          padding: const EdgeInsets.only(left: 12, right: 12),
                          child: Row(
                            children: [
                              Icon(Icons.add_rounded, size: 20, color: k.muted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _step,
                                  inputFormatters: [LengthLimitingTextInputFormatter(300)],
                                  style: const TextStyle(fontSize: 14),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: isShopping(t) ? 'Tambah barang, misal: Gula 1 kg 18rb' : 'Tambah ${itemWords(t).item}',
                                    hintStyle: TextStyle(color: k.muted),
                                  ),
                                  onSubmitted: (v) {
                                    if (v.trim().isEmpty) return;
                                    final (name, price) = isShopping(t) ? splitPrice(v) : (v.trim(), null);
                                    t.subtasks.add(Subtask(id: newId(), title: name, price: price));
                                    _step.clear();
                                    _save();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isShopping(t))
                    _ShoppingTotal(
                      task: t,
                      onBudget: () => _askAmount(context, 'Budget belanja', t.budget, (v) {
                        t.budget = v;
                        _save();
                      }),
                    ),
                  const SizedBox(height: 18),
                  const SectionLabel('Catatan'),
                  BeresCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: _notes,
                      maxLines: null,
                      minLines: 2,
                      inputFormatters: [LengthLimitingTextInputFormatter(10000)],
                      style: const TextStyle(fontSize: 14, height: 1.45),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Tulis catatan',
                        hintStyle: TextStyle(color: k.muted),
                      ),
                      onChanged: (_) => _saveSoon(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRepeat(Task t) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RepeatScreen(task: t, today: widget.store.today),
      ),
    );
    if (changed == true) _save();
  }
}

class _Prop extends StatelessWidget {
  const _Prop({required this.icon, required this.label, this.value, this.valueWidget, required this.onTap, this.first = false});
  final IconData icon;
  final String label;
  final String? value;
  final Widget? valueWidget;
  final VoidCallback onTap;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: k.line)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: k.muted),
            const SizedBox(width: 12),
            SizedBox(
              width: 78,
              child: Text(label, style: TextStyle(fontSize: 14, color: k.muted)),
            ),
            Expanded(
              child: valueWidget ?? Text(value!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: k.muted),
          ],
        ),
      ),
    );
  }
}

/// Isi angka rupiah lewat dialog. Kosongkan untuk menghapus.
Future<void> _askAmount(BuildContext context, String title, int? current, ValueChanged<int?> onSave) async {
  final k = BeresTokens.of(context);
  final c = TextEditingController(text: current?.toString() ?? '');
  void save(BuildContext ctx) {
    final digits = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 12 ? digits.substring(0, 12) : digits;
    // Maksimal Rp 999 miliar; angka lebih panjang dipotong supaya tidak meluap.
    onSave(clipped.isEmpty ? null : int.tryParse(clipped));
    Navigator.pop(ctx);
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: k.surface,
      title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)],
        onSubmitted: (_) => save(ctx),
        decoration: const InputDecoration(prefixText: 'Rp ', hintText: '0'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Batal', style: TextStyle(color: k.muted)),
        ),
        TextButton(
          onPressed: () => save(ctx),
          child: Text(
            'Simpan',
            style: TextStyle(color: k.isDark ? k.primary : k.strong, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

/// Total belanja dan sisa budget, dengan bar yang terisi.
class _ShoppingTotal extends StatelessWidget {
  const _ShoppingTotal({required this.task, required this.onBudget});
  final Task task;
  final VoidCallback onBudget;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context), total = shoppingTotal(task), budget = task.budget;
    final over = budget != null && total > budget;
    final fill = budget == null || budget == 0 ? 0.0 : (total / budget).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: BeresCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total', style: TextStyle(fontSize: 12, color: k.muted)),
                      Text(
                        rupiah(total),
                        style: k.display.copyWith(fontSize: 24, color: k.ink, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onBudget,
                  style: TextButton.styleFrom(foregroundColor: k.isDark ? k.primary : k.strong),
                  child: Text(budget == null ? '+ Atur budget' : 'Budget ${rupiah(budget)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            if (budget != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: fill),
                    duration: const Duration(milliseconds: 500),
                    curve: Motion.emphasized,
                    builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: k.line, color: over ? k.late : k.primary),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                over ? 'Lewat ${rupiah(total - budget)} dari budget' : 'Sisa ${rupiah(budget - total)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: over ? k.late : k.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
