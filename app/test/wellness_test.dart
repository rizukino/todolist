import 'dart:convert';

import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/habit.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:beres/domain/wellness.dart';
import 'package:flutter_test/flutter_test.dart';

final _day = DateTime(2026, 12, 5);
var _n = 0;

Task _t({Priority p = Priority.medium, DateTime? due, int? at, int steps = 0, int stepsDone = 0, bool repeat = false}) => Task(
  id: 't${_n++}',
  listId: 'inbox',
  title: 'Tugas $_n',
  priority: p,
  dueDate: due ?? _day,
  dueMinutes: at,
  repeat: repeat ? RepeatRule.daily() : const RepeatRule.none(),
  subtasks: [for (var i = 0; i < steps; i++) Subtask(id: 's$i', title: 'langkah', done: i < stepsDone)],
);

Future<(BeresStore, Map<String, String>)> _store({DateTime? now, Map<String, String> saved = const {}}) async {
  final clock = now ?? DateTime(2026, 12, 5, 9);
  final written = <String, String>{};
  final s =
      BeresStore(
          InMemoryRepository(clock: () => clock),
          clock: () => clock,
          persist: (k, v) => written[k] = v,
        )
        ..onboarded = true
        ..loadExtras(moodsJson: '{}', bodyJson: saved['body_v1'], dismissJson: saved['dismiss_v1']);
  await s.load();
  return (s, written);
}

void main() {
  group('beban', () {
    test('poin sesuai tabel spec', () {
      expect(taskLoad(_t(), _day), 1);
      expect(taskLoad(_t(p: Priority.high), _day), 2);
      expect(taskLoad(_t(due: _day.subtract(const Duration(days: 1))), _day), 1.5);
      expect(taskLoad(_t(steps: 3, stepsDone: 1), _day), 1.5);
      expect(taskLoad(_t(steps: 8), _day), 2, reason: 'langkah maksimal +1');
      expect(taskLoad(_t(at: 19 * 60), _day), 1.5);
      expect(taskLoad(_t(at: 18 * 60 + 59), _day), 1);
    });

    test('tugas beres tidak dihitung; batas tingkat', () {
      final done = _t()..completedAt = _day;
      expect(taskLoad(done, _day), 0);
      expect(loadLevel(3.75), LoadLevel.ringan);
      expect(loadLevel(4), LoadLevel.sedang);
      expect(loadLevel(7), LoadLevel.sedang);
      expect(loadLevel(7.25), LoadLevel.padat);
    });

    test('yang digeser: bukan penting, bukan lewat tenggat, bukan berulang; tanpa jam dulu; berhenti di Sedang', () {
      final keep = [_t(p: Priority.high), _t(p: Priority.high), _t(due: _day.subtract(const Duration(days: 2))), _t(repeat: true)];
      final timed = _t(at: 600), heavySteps = _t(steps: 4), light = _t(), light2 = _t();
      final all = [...keep, timed, heavySteps, light, light2];
      expect(dayLoad(all, _day), 11.5);
      final shift = tasksToShift(all, _day);
      expect(shift, [light, light2, heavySteps]); // 11,5 -> 10,5 -> 9,5 -> 7,5: sudah 3, berhenti
      expect(tasksToShift([_t(), _t()], _day), isEmpty, reason: 'hari ringan tidak ditawari');
    });
  });

  group('badan', () {
    test('json bolak-balik, nilai aneh dijepit', () {
      final b = BodyDay.fromJson(jsonDecode('{"m":[1,0,1],"w":45,"s":12}') as Map<String, dynamic>);
      expect(b.meals, [true, false, true]);
      expect(b.water, 30);
      expect(b.sleep, 9);
      expect(BodyDay.fromJson(b.toJson()).mealCount, 2);
      expect(BodyDay.fromJson({}).isEmpty, isTrue);
    });

    test('store menyimpan per tanggal, menolak hari depan, data rusak tidak membuat crash', () async {
      final (s, written) = await _store();
      s.updateBody(
        s.today,
        (b) => b
          ..meals[1] = true
          ..water += 2,
      );
      expect(s.bodyOn(s.today).water, 2);
      expect(jsonDecode(written['body_v1']!), {
        '2026-12-05': {
          'm': [0, 1, 0],
          'w': 2,
        },
      });
      s.updateBody(s.today.add(const Duration(days: 1)), (b) => b.water = 3);
      expect(s.body.length, 1);
      s.updateBody(
        s.today,
        (b) => b
          ..meals[1] = false
          ..water = 0,
      );
      expect(s.body, isEmpty, reason: 'hari yang kosong lagi dibuang');

      final (r, w2) = await _store(saved: {'body_v1': 'bukan json'});
      expect(r.body, isEmpty);
      expect(w2['body_v1_rusak'], 'bukan json');
    });
  });

  group('pola', () {
    final today = _day;
    DateTime ago(int n) => today.subtract(Duration(days: n));

    test('tanpa pembanding yang cukup: tidak ada pola', () {
      final p = findPatterns(today: today, moods: {ago(0): 2, ago(1): 5}, body: {}, focus: [], loadOn: (_) => 0);
      expect(p, isEmpty);
    });

    test('hari padat dengan mood lebih rendah', () {
      final moods = {for (var i = 0; i < 6; i++) ago(i): i < 3 ? 2 : 4};
      final p = findPatterns(today: today, moods: moods, body: {}, focus: [], loadOn: (d) => today.difference(d).inDays < 3 ? 9 : 2);
      expect(p.single.key, 'beban');
      expect(p.single.text, contains('2 lebih rendah'));
    });

    test('jam fokus, air, tidur, makan', () {
      final focus = [for (var i = 0; i < 6; i++) FocusSession(end: ago(i).add(Duration(hours: i < 4 ? 10 : 20)), minutes: 25)];
      final moods = {for (var i = 0; i < 6; i++) ago(i): i.isEven ? 5 : 3};
      final body = {
        for (var i = 0; i < 6; i++)
          ago(i): BodyDay(water: i.isEven ? 7 : 2, sleep: i.isEven ? 8 : 5, meals: i.isEven ? [true, true, true] : [false, true, false]),
      };
      final p = findPatterns(today: today, moods: moods, body: body, focus: focus, loadOn: (_) => 0);
      expect(p.map((x) => x.key), ['fokus', 'air', 'tidur', 'makan']);
      expect(p.first.text, contains('jam 08.00 sampai 10.00'));
    });
  });

  group('saran', () {
    test('aturan pertama yang cocok menang, yang ditutup dilewati', () {
      final sore = DateTime(2026, 12, 5, 16, 30);
      expect(pickNudge(now: sore, mood: 2, load: LoadLevel.ringan, focusedToday: false), Nudge.napas);
      expect(pickNudge(now: sore, mood: 2, load: LoadLevel.ringan, focusedToday: false, dismissed: {Nudge.napas}), Nudge.minum);
      final kenyang = BodyDay(water: 5, meals: [true, true, false]);
      expect(pickNudge(now: sore, mood: 4, body: kenyang, load: LoadLevel.padat, focusedToday: true), Nudge.peregangan);
      expect(pickNudge(now: sore, mood: 4, body: kenyang, load: LoadLevel.sedang, focusedToday: true), Nudge.jalan);
      expect(pickNudge(now: DateTime(2026, 12, 5, 9), mood: 4, load: LoadLevel.ringan, focusedToday: false), isNull);
      expect(pickNudge(now: DateTime(2026, 12, 5, 13, 5), mood: 4, load: LoadLevel.ringan, focusedToday: false), Nudge.makanSiang);
    });

    test('kartu yang ditutup hilang hari ini saja', () async {
      final (s, written) = await _store();
      s.dismiss('napas');
      expect(s.isDismissed('napas'), isTrue);
      final (besok, _) = await _store(now: DateTime(2026, 12, 6, 9), saved: {'dismiss_v1': written['dismiss_v1']!});
      expect(besok.isDismissed('napas'), isFalse);
      final (lagi, _) = await _store(saved: {'dismiss_v1': written['dismiss_v1']!});
      expect(lagi.isDismissed('napas'), isTrue);
    });
  });

  test('geser ke besok lalu urungkan', () async {
    final (s, _) = await _store();
    final open = s.todayTasks.where((t) => !t.done).take(2).toList();
    final before = {for (final t in open) t.id: t.dueDate};
    final undo = s.shiftToTomorrow(open);
    for (final t in open) {
      expect(s.byId(t.id)!.dueDate, DateTime(2026, 12, 6));
    }
    s.undoShift(undo);
    for (final t in open) {
      expect(s.byId(t.id)!.dueDate, before[t.id]);
    }
  });
}
