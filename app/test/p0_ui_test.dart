import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/home_screen.dart';
import 'package:beres/ui/repeat_screen.dart';
import 'package:beres/ui/tabs.dart';
import 'package:beres/ui/task_detail_screen.dart';
import 'package:beres/ui/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('mengetik di TaskDetailScreen lalu hapus dalam <600ms tidak menghidupkan ulang task', (tester) async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    final prefs = SharedPreferencesAsync();
    final now = DateTime(2026, 12, 5, 9);
    final repo = LocalRepository(prefs);
    final store = BeresStore(repo, clock: () => now);
    await store.load();
    // Tugas sendiri: data contoh ikut tanggal asli, bukan jam uji.
    final target = store.addQuick('Tugas uji hapus');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.mekar),
        home: CelebrationLayer(child: HomeScreen(store: store)),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    // Buka detail task pertama (gulir dulu: di atasnya ada baris minggu dan kartu rencana).
    await tester.scrollUntilVisible(find.text(target.title), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(target.title));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsOneWidget);

    // Ketik perubahan judul (memicu timer debounce 600ms), lalu langsung tekan Hapus (<600ms).
    final titleField = find.byType(TextField).first;
    await tester.enterText(titleField, 'Judul baru sebelum dihapus');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('Hapus tugas'),
      200,
      scrollable: find
          .descendant(
            of: find.descendant(of: find.byType(TaskDetailScreen), matching: find.byType(ListView)),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Hapus tugas'));
    await tester.pump();
    await tester.tap(find.text('Hapus tugas'));
    await tester.pumpAndSettle();
    // Lewati sisa jendela 600ms untuk memastikan timer/dispose tidak menulis balik.
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byType(TaskDetailScreen), findsNothing);
    expect(store.byId(target.id), isNull);
    final (_, diskTasks) = await LocalRepository(prefs).load();
    expect(diskTasks.any((t) => t.id == target.id), isFalse);
  });

  testWidgets('FocusView tetap aman saat ada dua tugas terbuka berjudul sama "Bayar listrik"', (tester) async {
    final now = DateTime(2026, 12, 5, 9);
    final store = BeresStore(InMemoryRepository(seed: false, clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    final t1 = store.addQuick('Bayar listrik');
    final t2 = store.addQuick('Bayar listrik');
    expect(t1.title, 'Bayar listrik');
    expect(t2.title, 'Bayar listrik');
    expect(t1.id, isNot(t2.id));

    final timer = FocusTimer();
    addTearDown(timer.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.mekar),
        home: Scaffold(
          body: FocusView(store: store, timer: timer),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    // Buka dropdown dan pilih salah satu "Bayar listrik".
    await tester.tap(find.byType(DropdownButton<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bayar listrik').last);
    await tester.pumpAndSettle();
    expect(timer.taskId, isIn([t1.id, t2.id]));

    // Saat tugas terpilih dicentang selesai, dropdown kembali ke null tanpa crash.
    store.toggleDone(timer.taskId!);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tombol + di tengah membuka lembar tulis yang langsung fokus; Tambahkan menambah tugas dan lembar tetap terbuka; ListTasksScreen membuka detail',
    (tester) async {
      final now = DateTime(2026, 12, 5, 9);
      final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
      await store.load();

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(BeresThemeId.mekar),
          home: CelebrationLayer(child: HomeScreen(store: store)),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing); // tidak ada kolom tulis tetap di Hari ini
      await tester.tap(find.bySemanticsLabel('Tulis tugas').last);
      await tester.pumpAndSettle();
      final quickField = tester.widget<TextField>(find.byType(TextField));
      expect(quickField.focusNode!.hasFocus, isTrue);
      final send = find.byTooltip('Tambahkan');
      expect(tester.widget<IconButton>(find.ancestor(of: find.byIcon(Icons.arrow_upward_rounded), matching: find.byType(IconButton))).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Baca novel');
      await tester.pump();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(store.todayTasks.any((t) => t.title == 'Baca novel'), isTrue);
      expect(find.text('1 tugas ditambahkan'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
      // Tutup lembar dengan mengetuk di luarnya.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      // Buka ListTasksScreen dan ketuk TaskTile -> membuka TaskDetailScreen.
      final inbox = store.inbox;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(BeresThemeId.mekar),
          home: CelebrationLayer(
            child: ListTasksScreen(store: store, list: inbox),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baca novel'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailScreen), findsOneWidget);
    },
  );

  testWidgets('layar desktop 1280x800 membatasi CalendarView dan RepeatScreen <= 600px tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime(2026, 12, 5, 9);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.tangguh),
        home: CelebrationLayer(child: HomeScreen(store: store)),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kalender'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final calSize = tester.getSize(find.byType(CalendarView));
    expect(calSize.width, lessThanOrEqualTo(CenteredBody.maxWidth));

    final sampleTask = Task(id: newId(), listId: 'inbox', title: 'Tagihan', dueDate: store.today, repeat: RepeatRule.monthly({5, 20}));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.kalem),
        home: RepeatScreen(task: sampleTask, today: store.today),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final repeatListWidth = tester.getSize(find.byType(ListView)).width;
    expect(repeatListWidth, lessThanOrEqualTo(CenteredBody.maxWidth));

    // Verifikasi kontras tema C-4 & H-5.
    expect(buildTheme(BeresThemeId.tangguh).snackBarTheme.actionTextColor, const Color(0xFF0B4DB8));
    expect(BeresTokens.forId(BeresThemeId.kalem).strong, const Color(0xFF23402F));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
  });
}
