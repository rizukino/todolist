import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'celebration.dart';
import 'task_detail_screen.dart';
import 'widgets.dart';

/// Tab bawah: Hari ini, Mendatang, List.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});
  final BeresStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0, _prev = 0;
  final _add = TextEditingController();

  @override
  void dispose() {
    _add.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.id);
    final store = widget.store;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              // Isi tab bergeser sedikit ke arah tab yang dituju sambil fade (gaya Ritme HR).
              child: AnimatedSwitcher(
                duration: Motion.fast,
                reverseDuration: const Duration(milliseconds: 150),
                switchInCurve: Motion.emphasized,
                transitionBuilder: (child, a) {
                  final incoming = child.key == ValueKey(_tab);
                  final dir = (_tab >= _prev ? 1.0 : -1.0) * (incoming ? 1 : -1);
                  return FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: Offset(.06 * dir, 0), end: Offset.zero).animate(a),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: switch (_tab) {
                    0 => _TodayView(store: store),
                    1 => _UpcomingView(store: store),
                    _ => _ListsView(store: store),
                  },
                ),
              ),
            ),
            AnimatedSize(
              duration: Motion.fast,
              curve: Motion.emphasized,
              child: _tab != 0
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 2, 14, 2),
                        decoration: BoxDecoration(
                          color: k.surface,
                          border: Border.all(color: k.line),
                          borderRadius: BorderRadius.circular(k.controlRadius),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.checkRadius.clamp(0, 14))),
                              child: Icon(Icons.add_rounded, size: 18, color: k.onStrong),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _add,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: copy.addHint,
                                  hintStyle: TextStyle(color: k.muted, fontSize: 14),
                                ),
                                style: const TextStyle(fontSize: 14),
                                onSubmitted: (v) {
                                  if (v.trim().isEmpty) return;
                                  store.addQuick(v);
                                  _add.clear();
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            _TabBar(
              index: _tab,
              onTap: (i) => setState(() {
                _prev = _tab;
                _tab = i;
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    const labels = ['Hari ini', 'Mendatang', 'List'];
    return Container(
      decoration: BoxDecoration(
        color: k.surface,
        border: Border(top: BorderSide(color: k.line)),
      ),
      padding: EdgeInsets.only(top: 8, bottom: 8 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final (i, l) in labels.indexed)
            Semantics(
              selected: i == index,
              button: true,
              child: InkWell(
                onTap: () => onTap(i),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: Motion.fast,
                  curve: Motion.emphasized,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: switch (k.id) {
                    BeresThemeId.mekar => BoxDecoration(color: i == index ? k.line : k.line.withValues(alpha: 0), borderRadius: BorderRadius.circular(999)),
                    BeresThemeId.tangguh => BoxDecoration(
                      border: Border(bottom: BorderSide(color: i == index ? k.primary : k.primary.withValues(alpha: 0), width: 3)),
                    ),
                    BeresThemeId.kalem => const BoxDecoration(),
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: Motion.fast,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: i == index ? k.ink : k.muted,
                          fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                        ),
                        child: Text(l),
                      ),
                      if (k.id == BeresThemeId.kalem)
                        AnimatedContainer(
                          duration: Motion.fast,
                          margin: const EdgeInsets.only(top: 3),
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(color: i == index ? k.primary : Colors.transparent, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _editName(BuildContext context, BeresStore store) async {
  final k = BeresTokens.of(context);
  final c = TextEditingController(text: store.userName);
  void save(BuildContext ctx) {
    store.setName(c.text);
    Navigator.pop(ctx);
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: k.surface,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => save(ctx),
          decoration: const InputDecoration(labelText: 'Nama kamu', hintText: 'Misal: Salsa Nabila'),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: k.strong, foregroundColor: k.onStrong),
            onPressed: () => save(ctx),
            child: const Text('Simpan'),
          ),
        ),
      ]),
    ),
  );
}

class _TodayView extends StatelessWidget {
  const _TodayView({required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.id);
    final tasks = store.todayTasks;
    final done = tasks.where((t) => t.done).length;
    final now = store.today;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        Text(
          '${hariNama[now.weekday - 1]}, ${now.day} ${bulanNama[now.month - 1]}',
          style: TextStyle(fontSize: 12.5, color: k.muted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        // Judul layar = sapaan. Ketuk untuk mengisi atau mengganti nama.
        Semantics(
          button: true,
          hint: 'Ganti nama',
          child: GestureDetector(
            onTap: () => _editName(context, store),
            child: Text(store.greeting.replaceFirst(', ', ',\n'), style: k.display.copyWith(color: k.ink, height: 1.08)),
          ),
        ),
        if (store.userName.trim().isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _editName(context, store),
              style: TextButton.styleFrom(
                foregroundColor: k.isDark ? k.primary : k.strong,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 40),
                alignment: Alignment.centerLeft,
              ),
              child: const Text('+ Isi namamu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        const SizedBox(height: 16),
        if (tasks.isEmpty)
          BeresCard(
            padding: const EdgeInsets.all(18),
            child: Text(copy.emptyToday, style: const TextStyle(fontWeight: FontWeight.w600)),
          )
        else ...[
          ProgressSignature(done: done, total: tasks.length),
          const SizedBox(height: 14),
          for (final t in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: TaskTile(store: store, task: t),
            ),
        ],
      ],
    );
  }
}

class _UpcomingView extends StatelessWidget {
  const _UpcomingView({required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final days = store.upcoming;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        Text('Mendatang', style: k.display.copyWith(color: k.ink)),
        const SizedBox(height: 16),
        if (days.isEmpty) Text('Tujuh hari ke depan masih kosong.', style: TextStyle(color: k.muted)),
        for (final e in days.entries) ...[
          SectionLabel(formatTanggal(e.key)),
          for (final t in e.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: TaskTile(store: store, task: t),
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ListsView extends StatelessWidget {
  const _ListsView({required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: [
        Text('List', style: k.display.copyWith(color: k.ink)),
        const SizedBox(height: 16),
        BeresCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, l) in store.lists.indexed)
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _ListTasksScreen(store: store, list: l),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      border: i == 0 ? null : Border(top: BorderSide(color: k.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ListDot(
                            color: k.listColor(l.color),
                            name: l.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${store.tasksIn(l.id).where((t) => !t.done).length}',
                          style: TextStyle(color: k.muted, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        Icon(Icons.chevron_right_rounded, color: k.muted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ListTasksScreen extends StatelessWidget {
  const _ListTasksScreen({required this.store, required this.list});
  final BeresStore store;
  final TaskList list;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: k.bg, surfaceTintColor: Colors.transparent),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final tasks = sortForToday(store.tasksIn(list.id), store.today);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(list.name, style: k.display.copyWith(color: k.ink)),
              const SizedBox(height: 16),
              if (tasks.isEmpty) Text('Belum ada task di list ini.', style: TextStyle(color: k.muted)),
              for (final t in tasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: TaskTile(store: store, task: t),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Satu baris task: centang, judul, dan keterangan (list, lewat tenggat, penting, jam, langkah).
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.store, required this.task});
  final BeresStore store;
  final Task task;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.id);
    final t = task;
    final meta = TextStyle(fontSize: 12, color: k.muted);
    final list = store.listOf(t);
    return Material(
      color: k.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(k.tileRadius),
        side: BorderSide(color: k.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(k.tileRadius),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TaskDetailScreen(store: store, taskId: t.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BeresCheck(
                value: t.done,
                label: t.title,
                onChanged: (pos) {
                  final wasDone = t.done;
                  final allDone = store.toggleDone(t.id);
                  if (!wasDone) CelebrationLayer.of(context).burst(pos, big: allDone);
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.3,
                          fontWeight: t.done ? FontWeight.w500 : FontWeight.w600,
                          color: t.done ? k.muted : k.ink,
                          decoration: t.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 10,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ListDot(color: k.listColor(list.color), name: list.name, style: meta),
                          if (t.isOverdue(store.today))
                            Text(
                              copy.late(store.daysLate(t)),
                              style: meta.copyWith(color: k.late, fontWeight: FontWeight.w600),
                            ),
                          if (!t.done && t.priority == Priority.high)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.flag_outlined, size: 13, color: k.late),
                                const SizedBox(width: 3),
                                Text(
                                  'Penting',
                                  style: meta.copyWith(color: k.late, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          if (t.dueMinutes != null) Text(formatJam(t.dueMinutes!), style: meta),
                          if (t.subtasks.isNotEmpty) Text('${t.stepsDone} dari ${t.subtasks.length} ${itemWords(t).item}', style: meta),
                          if (t.repeat.repeats && t.subtasks.isEmpty) Icon(Icons.repeat_rounded, size: 13, color: k.muted, semanticLabel: t.repeat.describe()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
