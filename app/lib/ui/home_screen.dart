import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/quick_parse.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import '../theme/copy.dart';
import 'breathe.dart';
import 'celebration.dart';
import 'tabs.dart';
import 'today.dart';
import 'task_detail_screen.dart';
import 'widgets.dart';

/// Lima tab: Hari ini, Kalender, Fokus (tengah), Kebiasaan, Saya.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});
  final BeresStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0, _prev = 0;
  final _add = QuickAddController();
  final _addFocus = FocusNode();
  final _timer = FocusTimer();
  late final _day = ValueNotifier<DateTime>(widget.store.today);

  @override
  void initState() {
    super.initState();
    _add.addListener(() => setState(() {}));
    _timer
      ..sound = widget.store.focusSound
      ..volume = widget.store.focusVolume
      ..onAudioChanged = widget.store.setFocusAudio;
    _timer.onDone = (min, taskId) {
      final title = taskId == null ? null : widget.store.byId(taskId)?.title;
      widget.store.addFocus(min, taskTitle: title);
      if (!mounted) return;
      final size = MediaQuery.sizeOf(context);
      CelebrationLayer.of(context).burst(Offset(size.width / 2, size.height / 3), big: true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sesi fokus $min menit selesai. Istirahat sebentar, ya.'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(label: 'Jeda napas 2 menit', onPressed: () => openBreathing(context)),
        ),
      );
    };
  }

  @override
  void dispose() {
    _add.dispose();
    _addFocus.dispose();
    _timer.dispose();
    _day.dispose();
    super.dispose();
  }

  void _submitQuick() {
    final v = _add.text;
    if (v.trim().isEmpty) {
      _addFocus.requestFocus();
      return;
    }
    // Di Hari ini, tugas baru masuk ke tanggal yang sedang dilihat di baris minggu.
    widget.store.addQuick(v, day: _tab == 0 ? _day.value : null);
    _add.clear();
    // Kolom tetap terbuka supaya bisa langsung menulis tugas berikutnya.
    _addFocus.requestFocus();
  }

  void _go(int i) => setState(() {
    _prev = _tab;
    _tab = i;
  });

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final preview = _add.text.trim().isEmpty ? const <(String, String)>[] : parseQuick(_add.text, DateTime.now()).chipItems(store.today);
        _add.mark = k.isDark ? k.primary : k.strong;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: CenteredBody(
                    // Isi tab bergeser sedikit ke arah tab yang dituju sambil fade (gaya Ritme HR).
                    // Antar tab bergeser seperti halaman: yang baru masuk dari arah tab tujuan, yang lama keluar ke sisi lain.
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: context.motion(const Duration(milliseconds: 380)),
                        switchInCurve: Motion.emphasized,
                        switchOutCurve: Motion.emphasized.flipped,
                        layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
                        transitionBuilder: (child, a) {
                          final incoming = child.key == ValueKey(_tab);
                          final dir = (_tab >= _prev ? 1.0 : -1.0) * (incoming ? 1 : -1);
                          return SlideTransition(
                            position: Tween(begin: Offset(dir, 0), end: Offset.zero).animate(a),
                            child: child,
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_tab),
                          child: switch (_tab) {
                            0 => TodayView(store: store, day: _day, onGo: _go, onWrite: _addFocus.requestFocus),
                            1 => CalendarView(store: store),
                            2 => FocusView(store: store, timer: _timer),
                            3 => HabitsView(store: store),
                            _ => MeView(store: store),
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                CenteredBody(
                  alignment: Alignment.bottomCenter,
                  child: AnimatedSize(
                    duration: Motion.fast,
                    curve: Motion.emphasized,
                    alignment: Alignment.bottomCenter,
                    child: _tab != 0
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Pratinjau hasil membaca kalimat: tanggal, jam, ulangi, list.
                                AnimatedSize(
                                  duration: Motion.fast,
                                  curve: Motion.emphasized,
                                  child: preview.isEmpty
                                      ? const SizedBox(width: double.infinity)
                                      : Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final (kind, label) in preview)
                                                TweenAnimationBuilder<double>(
                                                  key: ValueKey(kind),
                                                  tween: Tween(begin: 0, end: 1),
                                                  duration: context.motion(Motion.fast),
                                                  curve: Motion.spring,
                                                  builder: (_, v, child) => Transform.scale(scale: .7 + .3 * v, child: child),
                                                  child: Container(
                                                    padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
                                                    decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.controlRadius)),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(_chipIcon(kind), size: 14, color: k.onStrong),
                                                        const SizedBox(width: 5),
                                                        Text(
                                                          label,
                                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: k.onStrong),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                ),
                                Container(
                                  padding: const EdgeInsets.fromLTRB(8, 2, 14, 2),
                                  decoration: BoxDecoration(
                                    color: k.surface,
                                    border: Border.all(color: k.line),
                                    borderRadius: BorderRadius.circular(k.controlRadius),
                                  ),
                                  child: Row(
                                    children: [
                                      Semantics(
                                        button: true,
                                        label: 'Tambah tugas',
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _submitQuick,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 8),
                                            child: Container(
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.checkRadius.clamp(0, 14))),
                                              child: Icon(Icons.add_rounded, size: 18, color: k.onStrong),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextField(
                                          controller: _add,
                                          focusNode: _addFocus,
                                          inputFormatters: [LengthLimitingTextInputFormatter(500)],
                                          textInputAction: TextInputAction.done,
                                          decoration: InputDecoration(
                                            border: InputBorder.none,
                                            hint: _RotatingHint(
                                              first: copy.addHint,
                                              style: TextStyle(color: k.muted, fontSize: 14),
                                            ),
                                          ),
                                          style: const TextStyle(fontSize: 14),
                                          onSubmitted: (_) => _submitQuick(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                ListenableBuilder(
                  listenable: _timer,
                  builder: (context, _) => _TabBar(index: _tab, onTap: _go, timerLabel: _timer.active ? _timer.label : null),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

IconData _chipIcon(String kind) => switch (kind) {
  'date' => Icons.event_rounded,
  'time' => Icons.schedule_rounded,
  'repeat' => Icons.repeat_rounded,
  'priority' => Icons.flag_rounded,
  _ => Icons.tag_rounded,
};

/// Kolom tambah cepat yang menandai bagian kalimat yang dikenali (tanggal, jam, ulangi, #list, !).
class QuickAddController extends TextEditingController {
  Color mark = Colors.black;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    // Selama kata masih disusun keyboard, tampilkan apa adanya supaya garis bawah susunan tetap benar.
    if (text.isEmpty || (withComposing && value.composing.isValid && !value.composing.isCollapsed)) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    final spans = parseQuick(text, DateTime.now()).spans;
    if (spans.isEmpty) return TextSpan(style: style, text: text);
    final hl = (style ?? const TextStyle()).copyWith(color: mark, fontWeight: FontWeight.w800, backgroundColor: mark.withValues(alpha: .1));
    final out = <TextSpan>[];
    var i = 0;
    for (final (a, b) in spans) {
      if (a < i || b > text.length) continue;
      if (a > i) out.add(TextSpan(text: text.substring(i, a)));
      out.add(TextSpan(text: text.substring(a, b), style: hl));
      i = b;
    }
    if (i < text.length) out.add(TextSpan(text: text.substring(i)));
    return TextSpan(style: style, children: out);
  }
}

/// Petunjuk kolom yang bergantian menampilkan contoh kalimat yang bisa dibaca.
class _RotatingHint extends StatefulWidget {
  const _RotatingHint({required this.first, required this.style});
  final String first;
  final TextStyle style;

  @override
  State<_RotatingHint> createState() => _RotatingHintState();
}

class _RotatingHintState extends State<_RotatingHint> {
  static const _examples = ['beli susu besok jam 7', 'bayar listrik tiap tgl 20 #rumah', 'kirim laporan jumat jam 3 sore !'];
  int _i = 0;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Saat animasi dikurangi, petunjuknya tetap satu dan tidak berganti-ganti.
    if (context.reduceMotion) {
      _t?.cancel();
      _t = null;
      _i = 0;
    } else {
      _t ??= Timer.periodic(const Duration(seconds: 4), (_) => setState(() => _i = (_i + 1) % (_examples.length + 1)));
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _i == 0 ? widget.first : 'Coba: ${_examples[_i - 1]}';
    return Semantics(
      label: widget.first,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: context.motion(Motion.fast),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a),
            child: c,
          ),
        ),
        layoutBuilder: (cur, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, ?cur]),
        child: Text(text, key: ValueKey(_i), style: widget.style, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onTap, this.timerLabel});
  final int index;
  final ValueChanged<int> onTap;
  final String? timerLabel;

  static const _items = [
    ('Hari ini', Icons.wb_sunny_rounded),
    ('Kalender', Icons.calendar_month_rounded),
    ('Fokus', Icons.timer_rounded),
    ('Kebiasaan', Icons.local_fire_department_rounded),
    ('Saya', Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: k.surface,
        border: Border(top: BorderSide(color: k.line)),
      ),
      padding: EdgeInsets.only(top: 6, bottom: 6 + MediaQuery.paddingOf(context).bottom),
      // Satu penanda yang meluncur ke tab yang dipilih (pegas seperti Ritme HR).
      child: CenteredBody(
        alignment: Alignment.center,
        child: LayoutBuilder(
          builder: (context, box) {
            final slot = box.maxWidth / _items.length, bar = k.id == BeresThemeId.tangguh;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: context.motion(Motion.slide),
                  curve: Motion.spring,
                  left: slot * index + (slot - 52) / 2,
                  top: bar ? 0 : 4,
                  width: 52,
                  height: bar ? 3 : 30,
                  child: AnimatedOpacity(
                    duration: Motion.fast,
                    opacity: index == 2 ? 0 : 1, // tab Fokus punya tombolnya sendiri
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: switch (k.id) {
                          BeresThemeId.mekar => k.line,
                          BeresThemeId.tangguh => k.primary,
                          BeresThemeId.kalem => k.primary.withValues(alpha: .14),
                        },
                        borderRadius: BorderRadius.circular(k.pill ? 999 : (bar ? 2 : 10)),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, (label, icon)) in _items.indexed)
                      Expanded(
                        child: Semantics(
                          selected: i == index,
                          button: true,
                          label: i == 2 && timerLabel != null ? 'Fokus, sisa $timerLabel' : label,
                          excludeSemantics: true,
                          child: InkWell(
                            onTap: () => onTap(i),
                            borderRadius: BorderRadius.circular(k.radius),
                            child: i == 2 ? _center(k, icon) : _item(context, k, i, label, icon),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _item(BuildContext context, BeresTokens k, int i, String label, IconData icon) {
    final on = i == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 52,
            height: 30,
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: on ? (k.isDark ? k.primary : k.strong) : k.muted),
              duration: Motion.fast,
              builder: (_, c, _) => Icon(icon, size: 22, color: c),
            ),
          ),
          const SizedBox(height: 2),
          AnimatedDefaultTextStyle(
            duration: Motion.fast,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: on ? k.ink : k.muted,
              fontFamily: DefaultTextStyle.of(context).style.fontFamily,
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
          ),
        ],
      ),
    );
  }

  /// Tombol tengah yang menonjol; saat timer jalan menampilkan sisa waktunya.
  Widget _center(BeresTokens k, IconData icon) {
    final on = index == 2;
    return Center(
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.emphasized,
        width: timerLabel != null ? 64 : 52,
        height: 52,
        decoration: BoxDecoration(
          color: k.strong,
          borderRadius: BorderRadius.circular(k.pill ? 999 : k.radius + 4),
          // Tanpa bayangan (aturan Flat di DESIGN.md); saat aktif diberi cincin warna latar sebagai penanda.
          border: Border.all(color: on ? k.primary.withValues(alpha: .35) : Colors.transparent, width: 3, strokeAlign: BorderSide.strokeAlignOutside),
        ),
        alignment: Alignment.center,
        child: timerLabel != null
            ? Text(
                timerLabel!,
                style: TextStyle(color: k.onStrong, fontWeight: FontWeight.w800, fontSize: 13, fontFeatures: const [FontFeature.tabularFigures()]),
              )
            : Icon(icon, color: k.onStrong, size: 26),
      ),
    );
  }
}

Future<void> editName(BuildContext context, BeresStore store) async {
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
        ],
      ),
    ),
  );
}

/// Semua list dengan jumlah tugas yang belum selesai (di tab Saya).
class ListsCard extends StatelessWidget {
  const ListsCard({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return BeresCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, l) in store.lists.indexed)
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ListTasksScreen(store: store, list: l),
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
    );
  }
}

class ListTasksScreen extends StatelessWidget {
  const ListTasksScreen({super.key, required this.store, required this.list});
  final BeresStore store;
  final TaskList list;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: k.bg, surfaceTintColor: Colors.transparent),
      body: CenteredBody(
        child: ListenableBuilder(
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
    final copy = BeresCopy.of(k.voice);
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
                  if (!wasDone) celebrateDone(context, pos, allDone: allDone);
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
                          if (isShopping(t) && shoppingTotal(t) > 0) Text(rupiah(shoppingTotal(t)), style: meta),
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
