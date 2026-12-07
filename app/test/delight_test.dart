import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/quick_parse.dart';
import 'package:beres/domain/streak.dart';
import 'package:beres/domain/task.dart';
import 'package:beres/platform/home_widget.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/home_screen.dart';
import 'package:beres/ui/recap.dart';
import 'package:beres/ui/swipe.dart';
import 'package:beres/ui/tabs.dart';
import 'package:beres/ui/task_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

final _now = DateTime(2026, 12, 5, 9); // Sabtu

Future<BeresStore> _store() async {
  final s = BeresStore(InMemoryRepository(clock: () => _now), clock: () => _now)..loadExtras();
  await s.load();
  return s;
}

Widget _wrap(Widget child, {BeresThemeId theme = BeresThemeId.mekar, bool still = false}) => MediaQuery(
  data: MediaQueryData(size: const Size(360, 740), disableAnimations: still),
  child: MaterialApp(
    theme: buildTheme(theme),
    home: CelebrationLayer(child: child),
  ),
);

DateTime _d(int day, [int month = 12]) => DateTime(2026, month, day);

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  hapusTests();

  group('streak dengan hari libur', () {
    test('satu hari bolong dalam sepekan tidak memutus rentetan', () {
      final s = computeStreak(_now, {_d(5), _d(4), _d(2), _d(1), _d(30, 11)});
      expect(s.count, 5);
      expect(s.restDays, {_d(3)});
      expect(s.activeToday, isTrue);
      expect(s.restLeftThisWeek, isFalse);
    });

    test('bolong kedua di pekan yang sama memutus rentetan', () {
      final s = computeStreak(_now, {_d(5), _d(4), _d(2), _d(30, 11)});
      expect(s.count, 3);
      expect(s.restDays, {_d(3)});
    });

    test('hari ini belum ada yang beres: rentetan tetap utuh dari kemarin', () {
      final s = computeStreak(_now, {_d(4), _d(3)});
      expect(s.count, 2);
      expect(s.activeToday, isFalse);
      expect(s.restLeftThisWeek, isTrue);
    });

    test('tanpa kegiatan sama sekali: nol', () {
      expect(computeStreak(_now, {}).count, 0);
      expect(computeStreak(_now, {_d(5)}).restDays, isEmpty);
    });

    test('store menghitung dari tugas beres dan sesi fokus', () async {
      final s = await _store();
      s.toggleDone(s.todayTasks.first.id);
      expect(s.streak.activeToday, isTrue);
      expect(s.streak.count, greaterThanOrEqualTo(1));
    });
  });

  test('ketik bebas: bagian yang dikenali punya posisi di kalimat asli', () {
    const text = 'beli susu besok jam 7';
    final p = parseQuick(text, _now);
    expect(p.title, 'Beli susu');
    expect(p.minutes, 7 * 60);
    expect([for (final (a, b) in p.spans) text.substring(a, b)], ['besok', 'jam 7']);
    final q = parseQuick('  bayar listrik tiap tgl 20 #rumah !', _now);
    expect([for (final (a, b) in q.spans) '  bayar listrik tiap tgl 20 #rumah !'.substring(a, b)], ['tiap tgl 20', '#rumah', '!']);
    expect(q.chipItems(_now).map((c) => c.$1), containsAll(['repeat', 'list', 'priority']));
  });

  testWidgets('combo: centang beruntun dalam 45 detik menambah hitungan', (tester) async {
    await tester.pumpWidget(_wrap(const SizedBox()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    final layer = tester.state<CelebrationLayerState>(find.byType(CelebrationLayer));
    expect(layer.registerDone(_now), 1);
    expect(layer.registerDone(_now.add(const Duration(seconds: 20))), 2);
    expect(layer.registerDone(_now.add(const Duration(seconds: 40))), 3);
    expect(layer.registerDone(_now.add(const Duration(minutes: 3))), 1);
    expect(comboText(BeresThemeId.tangguh, 3), 'Combo x3');
  });

  testWidgets('geser ke kanan melewati ambang menandai beres; geseran pendek tidak', (tester) async {
    var commits = 0;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: SwipeToDone(
            done: false,
            onCommit: (_) => commits++,
            child: const SizedBox(height: 56, child: Text('Tugas')),
          ),
        ),
      ),
    );
    await tester.drag(find.text('Tugas'), const Offset(30, 0));
    await tester.pumpAndSettle();
    expect(commits, 0);
    await tester.drag(find.text('Tugas'), const Offset(220, 0));
    await tester.pumpAndSettle();
    expect(commits, 1);
  });

  testWidgets('menggeser baris di Hari ini menyelesaikan tugasnya', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    final t = s.todayTasks.firstWhere((t) => !t.done);
    await tester.pumpWidget(_wrap(HomeScreen(store: s)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.drag(find.text(t.title), const Offset(240, 0));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(s.byId(t.id)!.done, isTrue);
    tester.view.reset();
  });

  testWidgets('Fokus: batal menumpahkan teh tanpa mencatat sesi', (tester) async {
    final t = FocusTimer();
    var recorded = 0;
    t.onDone = (_, _) => recorded++;
    t.start();
    await tester.pump(const Duration(seconds: 3));
    t.cancel();
    expect(t.spilled, isTrue);
    expect(t.spillCount, 1);
    expect(t.active, isFalse);
    expect(recorded, 0);
    t.start();
    expect(t.spilled, isFalse);
    t.stop();
    t.dispose();
  });

  testWidgets('pemandangan dengan mood tetap diam saat animasi dikurangi', (tester) async {
    final s = await _store();
    s.setMood(s.today, 1);
    await tester.pumpWidget(_wrap(HomeScreen(store: s), still: true));
    await tester.pumpAndSettle(); // tidak pernah selesai kalau hujan terus bergerak
    expect(find.bySemanticsLabel(RegExp('^Pemandangan, hujan')), findsOneWidget);
  });

  group('recap', () {
    test('mood paling sering; kalau seri, yang lebih baik', () async {
      final s = await _store();
      for (final (i, m) in [2, 4, 2, 4, 5].indexed) {
        s.setMood(s.today.subtract(Duration(days: i)), m);
      }
      expect(RecapData(s).topMood, 4);
    });

    testWidgets('enam halaman bisa dilewati, halaman akhir bisa disimpan', (tester) async {
      tester.view.physicalSize = const Size(720, 1480);
      tester.view.devicePixelRatio = 2;
      final s = await _store();
      await tester.pumpWidget(_wrap(RecapScreen(store: s), still: true));
      await tester.pumpAndSettle();
      expect(find.text('5 sampai 5 Des'), findsNothing);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('Berikutnya'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Simpan gambar'), findsOneWidget);
      expect(find.text('tugas beres'), findsOneWidget);
      tester.view.reset();
    });
  });

  testWidgets('widget layar utama: judul, tiga tugas, dan gambar pemandangan', (tester) async {
    final s = await _store();
    final c = HomeWidgetContent(s);
    expect(c.lines.length, lessThanOrEqualTo(3));
    expect(c.title, contains('beres'));
    final img = await tester.runAsync(() => renderWidgetScene(c));
    expect(img!.width, 960);
    expect(img.height, 360);
  });
}

void hapusTests() {
  testWidgets('geser ke kiri menghapus tugas, Urungkan mengembalikannya', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    final t = s.todayTasks.firstWhere((t) => !t.done);
    await tester.pumpWidget(_wrap(HomeScreen(store: s)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.drag(find.text(t.title), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(s.byId(t.id), isNotNull, reason: 'geseran pendek tidak menghapus');
    await tester.drag(find.text(t.title), const Offset(-240, 0));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(s.byId(t.id), isNull);
    expect(find.text('"${t.title}" dihapus'), findsOneWidget);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(s.byId(t.id), isNotNull);
    tester.view.reset();
  });

  testWidgets('Hari ini kosong mengajak menulis; Enter menambah tugas dan kolom tetap siap', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    s.applyProfile(areas: {'kerja', 'konten'});
    await tester.pumpWidget(_wrap(HomeScreen(store: s)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(s.todayTasks, isEmpty);
    expect(find.text('Apa yang mau kamu beresin hari ini?'), findsOneWidget);
    await tester.ensureVisible(find.text('Tulis tugas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis tugas'));
    await tester.pumpAndSettle();
    final field = find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus);
    expect(field, findsOneWidget);
    await tester.enterText(field, 'Beli bekal anak');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(s.todayTasks.single.title, 'Beli bekal anak');
    expect(find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus), findsOneWidget);
    tester.view.reset();
  });

  testWidgets('detail tugas: langkah tersembunyi, Jadikan tugas sendiri, Simpan menutup', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    s.applyProfile(areas: {'kerja'});
    final t = s.addQuick('Siapkan pagi');
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(
                  builder: (_) => TaskDetailScreen(store: s, taskId: t.id),
                ),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Langkah'), findsNothing);
    expect(find.text('Simpan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Hapus tugas'),
      200,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('Hapus tugas'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah langkah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tambah langkah'), 'Anter anak sekolah');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tambah langkah'), 'Beli bekal');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(s.byId(t.id)!.subtasks.map((x) => x.title), ['Anter anak sekolah', 'Beli bekal']);
    expect(find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus), findsOneWidget);
    expect(find.text('Tersimpan'), findsOneWidget);
    await tester.tap(find.byTooltip('Pilihan langkah').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan tugas sendiri'));
    await tester.pumpAndSettle();
    expect(s.byId(t.id)!.subtasks.single.title, 'Beli bekal');
    expect(s.todayTasks.map((x) => x.title), containsAll(['Siapkan pagi', 'Anter anak sekolah']));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('buka'), findsOneWidget);
    tester.view.reset();
  });

  testWidgets('detail tugas lama berkalimat panjang: Rapikan memecah jadi langkah, Urungkan mengembalikan', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    final t = s.addQuick('x');
    t.title = 'Masuk kerja teng. ada beberapa list yg harus aku lakuin. antara lain cek meta ads, cek konten, dan cek jadwal shooting';
    s.save(t);
    await tester.pumpWidget(_wrap(TaskDetailScreen(store: s, taskId: t.id)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('Rapikan jadi 3 langkah di Kerja'), findsOneWidget);
    await tester.tap(find.text('Rapikan jadi 3 langkah di Kerja'));
    await tester.pumpAndSettle();
    expect(s.byId(t.id)!.title, 'Masuk kerja');
    expect(find.text('Cek meta ads'), findsOneWidget);
    expect(find.text('Masuk kerja'), findsOneWidget);
    expect(find.textContaining('Rapikan jadi'), findsNothing);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(s.byId(t.id)!.subtasks, isEmpty);
    tester.view.reset();
  });

  testWidgets('hapus dari detail: layar tertutup, pesan hilang sendiri; Batalkan tetap bisa selagi tampil', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    final s = await _store();
    final t = s.addQuick('Tugas yang dihapus');
    final u = s.addQuick('Tugas yang dikembalikan');
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (c) => Scaffold(
            body: Column(
              children: [
                for (final x in [t, u])
                  TextButton(
                    onPressed: () => Navigator.of(c).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TaskDetailScreen(store: s, taskId: x.id),
                      ),
                    ),
                    child: Text('buka ${x.title}'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    Future<void> deleteFromDetail(Task x) async {
      await tester.tap(find.text('buka ${x.title}'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Hapus tugas'),
        200,
        scrollable: find.descendant(of: find.byType(TaskDetailScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.tap(find.text('Hapus tugas'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailScreen), findsNothing);
      expect(find.text('"${x.title}" dihapus'), findsOneWidget);
    }

    await deleteFromDetail(t);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('"${t.title}" dihapus'), findsNothing); // tidak menetap
    expect(s.byId(t.id), isNull);

    await deleteFromDetail(u);
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(s.byId(u.id), isNotNull);
    expect(find.text('"${u.title}" dihapus'), findsNothing);
    tester.view.reset();
  });
}
