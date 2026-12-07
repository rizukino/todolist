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

/// Satu tugas: judul, lalu baris-baris tenang (tanggal, pengingat, ulangi, prioritas, list, catatan).
/// Langkah tersembunyi di balik "Tambah langkah". Semua perubahan tersimpan sendiri; Simpan menutup layar.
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

  /// Kolom langkah terbuka (langkah disembunyikan sampai diminta).
  bool _stepOpen = false;
  final _stepFocus = FocusNode();

  /// Tanda "Tersimpan" sebentar setelah setiap simpan.
  bool _savedFlash = false;
  Timer? _flash;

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
    _flash?.cancel();
    _title.dispose();
    _notes.dispose();
    _step.dispose();
    _stepFocus.dispose();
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
    if (!mounted) return;
    _flash?.cancel();
    setState(() => _savedFlash = true);
    _flash = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _savedFlash = false);
    });
  }

  void _done() {
    _save();
    Navigator.pop(context);
  }

  void _addStep(Task t, String v) {
    if (v.trim().isEmpty) return;
    final (name, price) = isShopping(t) ? splitPrice(v) : (v.trim(), null);
    t.subtasks.add(Subtask(id: newId(), title: name, price: price));
    _step.clear();
    _save();
    _stepFocus.requestFocus();
  }

  /// Ajakan merapikan judul yang berupa kalimat panjang berisi daftar (tugas lama, atau judul yang diketik ulang).
  String? _tidyHint(Task t) {
    if (t.subtasks.isNotEmpty) return null;
    final store = widget.store;
    final drafts = store.read(t.title, except: t);
    if (drafts.length > 1) return 'Rapikan jadi ${drafts.length} ${_noun()}';
    final d = drafts.firstOrNull;
    if (d == null || d.steps.isEmpty) return null;
    final list = t.listId == store.inbox.id ? d.listName : null;
    return 'Rapikan jadi ${d.steps.length} detail${list == null ? '' : ' di $list'}';
  }

  String _noun() => BeresTokens.of(context).voice == BeresThemeId.tangguh ? 'misi' : 'tugas';

  void _tidy(Task t) {
    _typing?.cancel();
    final (:extra, :undo) = widget.store.tidyTitle(t);
    _title.text = t.title;
    _notes.text = t.notes;
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,

          content: Text(extra.isEmpty ? 'Dirapikan: ${t.subtasks.length} detail' : 'Dirapikan jadi ${extra.length + 1} ${_noun()}'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              undo();
              if (!mounted) return;
              _title.text = t.title;
              _notes.text = t.notes;
              setState(() {});
            },
          ),
        ),
      );
  }

  void _promote(Task t, Subtask s) {
    final messenger = ScaffoldMessenger.of(context);
    final n = widget.store.promoteStep(t, s);
    setState(() {});
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,

          content: Text('"${n.title}" jadi ${BeresTokens.of(context).voice == BeresThemeId.tangguh ? 'misi' : 'tugas'} sendiri'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              widget.store.delete(n.id);
              t.subtasks.add(s);
              widget.store.save(t);
            },
          ),
        ),
      );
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
            ListTile(
              leading: Icon(Icons.add_rounded, color: k.isDark ? k.primary : k.strong),
              title: Text(
                'List baru',
                style: TextStyle(fontWeight: FontWeight.w700, color: k.isDark ? k.primary : k.strong),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                final name = await askListName(context);
                if (name == null || !mounted) return;
                t.listId = widget.store.addList(name).id;
                _save();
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
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,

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
    final ink = k.isDark ? k.primary : k.strong;
    final noun = k.voice == BeresThemeId.tangguh ? 'misi' : 'tugas';
    final words = itemWords(t);
    final shopping = isShopping(t);
    final showSteps = t.subtasks.isNotEmpty || _stepOpen;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: k.bg,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Tutup', onPressed: () => Navigator.pop(context)),
        centerTitle: true,
        title: AnimatedOpacity(
          opacity: _savedFlash ? 1 : 0,
          duration: context.motion(Motion.fast),
          child: Semantics(
            liveRegion: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 16, color: k.muted),
                const SizedBox(width: 4),
                Text(
                  'Tersimpan',
                  style: TextStyle(fontSize: 13, color: k.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        // Simpan ada di bawah (jangkauan jempol), bukan di sini.
      ),
      bottomNavigationBar: BottomAction(label: 'Simpan', onPressed: _done),
      body: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BeresCheck(
                  value: t.done,
                  label: 'Tandai selesai',
                  onChanged: (pos) {
                    final was = t.done, all = widget.store.toggleDone(t.id);
                    if (!was) celebrateDone(context, pos, allDone: all);
                    setState(() {});
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: _title,
                    maxLines: null,
                    inputFormatters: [LengthLimitingTextInputFormatter(500)],
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25, decoration: t.done ? TextDecoration.lineThrough : null),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.only(top: 9),
                      hintText: 'Nama $noun',
                      hintStyle: TextStyle(color: k.muted),
                    ),
                    onChanged: (_) => _saveSoon(),
                  ),
                ),
              ],
            ),
            if (_tidyHint(t) case final hint?)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _tidy(t),
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: Text(hint),
                    style: TextButton.styleFrom(
                      foregroundColor: ink,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Prop(icon: Icons.calendar_today_outlined, label: 'Kapan', value: when, onTap: () => _pickDate(t), first: true),
                  _Prop(
                    icon: Icons.notifications_none_rounded,
                    label: 'Pengingat',
                    value: describeReminders(t.reminders, capital: true),
                    onTap: () => _openRepeat(t),
                  ),
                  _Prop(icon: Icons.repeat_rounded, label: 'Ulangi', value: t.repeat.describe(), onTap: () => _openRepeat(t)),
                  _Prop(
                    icon: Icons.folder_open_rounded,
                    label: 'List',
                    valueWidget: ListDot(
                      color: k.listColor(list.color),
                      name: list.name,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    onTap: () => _pickList(t),
                  ),
                  _Row(
                    icon: Icons.flag_outlined,
                    label: 'Prioritas',
                    child: Segmented<Priority>(
                      values: Priority.values,
                      labels: const ['Rendah', 'Sedang', 'Tinggi'],
                      selected: t.priority,
                      onChanged: (p) {
                        t.priority = p;
                        _save();
                      },
                    ),
                  ),
                  _Row(
                    icon: Icons.notes_rounded,
                    label: 'Catatan',
                    top: true,
                    child: TextField(
                      controller: _notes,
                      maxLines: null,
                      inputFormatters: [LengthLimitingTextInputFormatter(10000)],
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 14, height: 1.45),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        hintText: 'Tambah catatan',
                        hintStyle: TextStyle(color: k.muted),
                      ),
                      onChanged: (_) => _saveSoon(),
                    ),
                  ),
                  if (!showSteps)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() => _stepOpen = true);
                          WidgetsBinding.instance.addPostFrameCallback((_) => _stepFocus.requestFocus());
                        },
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text('Tambah detail'),
                        style: TextButton.styleFrom(
                          foregroundColor: ink,
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 18),
                    SectionLabel(words.list, trailing: t.subtasks.isEmpty ? null : '${t.stepsDone} dari ${t.subtasks.length}'),
                    for (final s in t.subtasks)
                      Row(
                        key: ObjectKey(s),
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
                              style: TextStyle(fontSize: 14.5, color: s.done ? k.muted : k.ink, decoration: s.done ? TextDecoration.lineThrough : null),
                            ),
                          ),
                          if (shopping)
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
                          PopupMenuButton<String>(
                            tooltip: 'Pilihan ${words.item}',
                            icon: Icon(Icons.more_horiz_rounded, size: 20, color: k.muted),
                            color: k.surface,
                            onSelected: (v) {
                              if (v == 'tugas') {
                                _promote(t, s);
                              } else {
                                t.subtasks.remove(s);
                                _save();
                              }
                            },
                            itemBuilder: (_) => [
                              if (!shopping) PopupMenuItem(value: 'tugas', child: Text('Jadikan $noun sendiri')),
                              PopupMenuItem(value: 'hapus', child: Text('Hapus ${words.item}')),
                            ],
                          ),
                        ],
                      ),
                    Row(
                      // Kunci tetap: baris tulis bergeser saat langkah bertambah, kolomnya jangan dibuat ulang (fokus hilang).
                      key: const ValueKey('step-input'),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.add_rounded, size: 20, color: k.muted),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _step,
                            focusNode: _stepFocus,
                            inputFormatters: [LengthLimitingTextInputFormatter(300)],
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(fontSize: 14.5),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: shopping ? 'Tambah detail, misal: Gula 1 kg 18rb' : 'Tambah detail',
                              hintStyle: TextStyle(color: k.muted),
                            ),
                            textInputAction: TextInputAction.next,
                            // Tetap di kolom: Enter menambah, lalu langsung tulis langkah berikutnya.
                            onEditingComplete: () {},
                            onSubmitted: (v) => _addStep(t, v),
                          ),
                        ),
                      ],
                    ),
                    if (shopping)
                      _ShoppingTotal(
                        task: t,
                        onBudget: () => _askAmount(context, 'Budget belanja', t.budget, (v) {
                          t.budget = v;
                          _save();
                        }),
                      ),
                  ],
                  const SizedBox(height: 28),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      label: Text('Hapus $noun'),
                      style: TextButton.styleFrom(
                        foregroundColor: k.late,
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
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
      borderRadius: BorderRadius.circular(k.tileRadius * .6),
      child: _Row(
        icon: icon,
        label: label,
        child: Row(
          children: [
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

/// Satu baris detail: ikon, label pendek, isinya. Dipisah garis tipis, tanpa kartu.
class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.child, this.top = false});
  final IconData icon;
  final String label;
  final Widget child;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: k.line)),
      ),
      child: Row(
        crossAxisAlignment: top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: k.muted),
          const SizedBox(width: 12),
          SizedBox(
            width: 80,
            child: Text(label, style: TextStyle(fontSize: 14, color: k.muted)),
          ),
          Expanded(child: child),
        ],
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
