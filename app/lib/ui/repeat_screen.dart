import 'package:material_ui/material_ui.dart';

import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import 'widgets.dart';

/// Atur pengulangan dan pengingat. Aturannya selalu dirangkum jadi satu kalimat.
class RepeatScreen extends StatefulWidget {
  const RepeatScreen({super.key, required this.task, required this.today});
  final Task task;
  final DateTime today;

  @override
  State<RepeatScreen> createState() => _RepeatScreenState();
}

class _RepeatScreenState extends State<RepeatScreen> {
  late RepeatFreq _freq = widget.task.repeat.freq;
  late int _every = widget.task.repeat.interval;
  late final Set<int> _wdays = {
    ...widget.task.repeat.weekdays.isEmpty ? {(widget.task.dueDate ?? widget.today).weekday} : widget.task.repeat.weekdays,
  };
  late final Set<int> _mdays = {
    ...widget.task.repeat.monthDays.isEmpty ? {(widget.task.dueDate ?? widget.today).day} : widget.task.repeat.monthDays,
  };
  late final Set<ReminderOffset> _rem = {...widget.task.reminders};
  late int? _minutes = widget.task.dueMinutes;

  RepeatRule get _rule => switch (_freq) {
    RepeatFreq.none => const RepeatRule.none(),
    RepeatFreq.daily => RepeatRule.daily(_every),
    RepeatFreq.weekly => RepeatRule.weekly(_wdays),
    RepeatFreq.monthly => RepeatRule.monthly(_mdays),
  };

  void _saveAndClose() {
    if (!_rule.isValid) return;
    widget.task
      ..repeat = _rule
      ..reminders = _rem
      ..dueMinutes = _minutes
      ..dueDate ??= widget.today;
    Navigator.pop(context, true);
  }

  Future<void> _pickTime() async {
    final m = _minutes ?? 9 * 60;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      cancelText: 'Tanpa jam',
      confirmText: 'Pilih',
    );
    setState(() => _minutes = t == null ? null : t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final rule = _rule;
    final next = rule.nextAfter(widget.task.dueDate ?? widget.today);
    final headline = '${rule.describe()}${rule.repeats && rule.isValid && _minutes != null ? ', jam ${formatJam(_minutes!)}' : ''}';
    final detail = [
      if (next != null) 'Berikutnya ${formatTanggal(next)}.',
      _rem.isEmpty ? 'Tanpa pengingat.' : 'Diingatkan ${describeReminders(_rem)}.',
    ].join(' ');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: k.bg,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text('Ulangi & ingatkan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: rule.isValid ? _saveAndClose : null,
            child: Text(
              'Simpan',
              style: TextStyle(fontWeight: FontWeight.w700, color: rule.isValid ? (k.isDark ? k.primary : k.strong) : k.muted),
            ),
          ),
        ],
      ),
      body: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Semantics(
              liveRegion: true,
              child: BeresCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.repeat_rounded, color: k.isDark ? k.primary : k.strong),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(headline, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3)),
                          const SizedBox(height: 4),
                          Text(detail, style: TextStyle(fontSize: 13, color: k.muted, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const SectionLabel('Ulangi'),
            Segmented<RepeatFreq>(
              values: RepeatFreq.values,
              labels: const ['Tidak', 'Harian', 'Mingguan', 'Bulanan'],
              selected: _freq,
              onChanged: (f) => setState(() => _freq = f),
            ),
            const SizedBox(height: 10),
            ..._picker(k),
            const SizedBox(height: 18),
            const SectionLabel('Jam'),
            BeresCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.schedule_rounded, color: k.muted),
                title: Text(
                  _minutes == null ? 'Tanpa jam' : formatJam(_minutes!),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                ),
                onTap: _pickTime,
              ),
            ),
            const SizedBox(height: 18),
            const SectionLabel('Ingatkan aku'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in ReminderOffset.values)
                  ToggleChip(label: r.chipLabel, on: _rem.contains(r), onTap: () => setState(() => _rem.contains(r) ? _rem.remove(r) : _rem.add(r))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _picker(BeresTokens k) {
    Widget grid(List<(int, String)> items, Set<int> sel, void Function(int) toggle) => GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 5,
      crossAxisSpacing: 5,
      children: [for (final (v, l) in items) ToggleChip(square: true, label: l, on: sel.contains(v), onTap: () => setState(() => toggle(v)))],
    );
    switch (_freq) {
      case RepeatFreq.none:
        return const [];
      case RepeatFreq.daily:
        return [
          BeresCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.remove_rounded), tooltip: 'Kurangi', onPressed: _every > 1 ? () => setState(() => _every--) : null),
                SizedBox(
                  width: 36,
                  child: Text(
                    '$_every',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                  ),
                ),
                IconButton(icon: const Icon(Icons.add_rounded), tooltip: 'Tambah', onPressed: _every < 365 ? () => setState(() => _every++) : null),
                const SizedBox(width: 6),
                const Text('hari sekali', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ];
      case RepeatFreq.weekly:
        return [
          grid([for (var d = 1; d <= 7; d++) (d, hariNama[d - 1].substring(0, 3))], _wdays, (d) => _wdays.contains(d) ? _wdays.remove(d) : _wdays.add(d)),
        ];
      case RepeatFreq.monthly:
        return [
          grid([for (var d = 1; d <= 31; d++) (d, '$d')], _mdays, (d) => _mdays.contains(d) ? _mdays.remove(d) : _mdays.add(d)),
          if (_rule.skipsShortMonths)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Bulan yang tidak punya tanggal itu akan dilewati.', style: TextStyle(fontSize: 12, color: k.muted)),
            ),
        ];
    }
  }
}
