import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/onboarding_screen.dart';
import 'package:beres/ui/today.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Aplikasi kecil yang ikut berganti tema seperti BeresApp.
Widget _app(BeresStore store, {double scale = 1}) => ListenableBuilder(
  listenable: store,
  builder: (_, _) => MediaQuery(
    data: MediaQueryData(size: const Size(360, 740), textScaler: TextScaler.linear(scale)),
    child: MaterialApp(
      theme: buildTheme(store.theme, voice: store.voice),
      home: CelebrationLayer(child: OnboardingScreen(store: store)),
    ),
  ),
);

Future<BeresStore> _store(Map<String, String> saved) async {
  final now = DateTime(2026, 12, 5, 9);
  final s = BeresStore(
    InMemoryRepository(clock: () => now),
    clock: () => now,
    persist: (k, v) => saved[k] = v,
  )..loadExtras();
  await s.load();
  return s;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('profiling penuh: nama, kesibukan, tipe, mood, lalu tema dipilihkan', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.devicePixelRatio = 2;
    final saved = <String, String>{};
    final store = await _store(saved);
    await tester.pumpWidget(_app(store));
    await _settle(tester);

    // Pemandangan di atas: mulai dari Matcha, nama muncul di langitnya.
    LandscapePainter scene() => tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<LandscapePainter>().last;
    expect(scene().k.id, BeresThemeId.kalem);
    await tester.enterText(find.byType(TextField), 'Salsa Nabila');
    await tester.pump();
    expect(find.text('Hai, Salsa'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await _settle(tester);

    await tester.tap(find.bySemanticsLabel('Kuliah'));
    await tester.tap(find.bySemanticsLabel('Self-care'));
    await tester.pump();
    await tester.tap(find.text('Lanjut'));
    await _settle(tester);

    // Lanjut belum bisa sebelum memilih tipe.
    expect(tester.widget<FilledButton>(find.ancestor(of: find.text('Lanjut'), matching: find.byType(FilledButton))).onPressed, isNull);
    await tester.tap(find.bySemanticsLabel(RegExp('^Gas kalau udah mepet')));
    await _settle(tester);
    expect(scene().k.id, BeresThemeId.tangguh, reason: 'tipe mepet mengubah pemandangan ke Midnight');
    expect(scene().grown, 2, reason: 'dua kesibukan, dua elemen tumbuh');
    await tester.tap(find.text('Lanjut'));
    await _settle(tester);

    await tester.tap(find.bySemanticsLabel('Lumayan'));
    await tester.pump();
    await tester.tap(find.text('Lihat hasilnya'));
    await tester.pump(const Duration(milliseconds: 500));
    // Jeda senyum dengan nama user sebelum hasilnya.
    expect(find.text('Halo, Salsa,'), findsOneWidget);
    expect(find.byType(SmileLoader), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    expect(find.byType(SmileLoader), findsNothing);

    expect(store.theme, BeresThemeId.tangguh);
    expect(store.voice, BeresThemeId.tangguh);
    expect(store.userName, 'Salsa Nabila');
    expect(store.moodOn(store.today), 4);
    expect(find.text('Midnight'), findsWidgets);

    // Geser ke Matcha lewat segmen: tampilan ganti, gaya bahasa tetap Lugas.
    await tester.tap(find.text('Matcha').last);
    await _settle(tester);
    expect(store.theme, BeresThemeId.kalem);
    expect(store.voice, BeresThemeId.tangguh);

    await tester.tap(find.text('Yuk masuk, Salsa'));
    await tester.pump(const Duration(seconds: 2));
    expect(store.onboarded, isTrue);
    expect(saved['onboarded'], 'true');
    // Tugas contoh dibuang; tugas pertama hanya jadi saran, tidak ada yang masuk daftar tanpa diketuk.
    expect(store.todayTasks, isEmpty);
    expect(store.starterAreas, ['kuliah', 'selfcare']);
    expect(saved['starter_v1'], '["kuliah","selfcare"]');
    store.addStarter('kuliah');
    expect(store.todayTasks.single.title, 'Cek tenggat tugas kuliah minggu ini');
    expect(store.starterAreas, ['selfcare']);
    store.dismissStarter();
    expect(store.starterAreas, isEmpty);
    expect(saved['profile_v1'], contains('rush'));
    expect(store.moods.keys, [store.today]); // tanpa mood contoh
    tester.view.reset();
  });

  testWidgets('Lewati langsung ke hasil tanpa menambah tugas', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.devicePixelRatio = 2;
    final store = await _store({});
    final before = store.todayTasks.length;
    await tester.pumpWidget(_app(store));
    await _settle(tester);
    await tester.tap(find.text('Lewati'));
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    expect(find.text('Pilih ruangmu'), findsOneWidget);
    await tester.tap(find.text('Masuk ke Beres'));
    await tester.pump(const Duration(seconds: 2));
    expect(store.onboarded, isTrue);
    expect(store.todayTasks.length, before);
    tester.view.reset();
  });

  testWidgets('huruf 200%: semua langkah onboarding tidak terpotong', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.devicePixelRatio = 2;
    final store = await _store({});
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(
      '${d.exceptionAsString().split('\n').first} @ ${RegExp(r'onboarding_screen.dart:\d+').allMatches(d.toString()).map((m) => m[0]).take(2).join(',')}',
    );
    await tester.pumpWidget(_app(store, scale: 2));
    await _settle(tester);
    for (var i = 0; i < 4; i++) {
      if (i == 2) {
        await tester.ensureVisible(find.bySemanticsLabel(RegExp('^Ngalir aja')));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(RegExp('^Ngalir aja')));
        await tester.pump();
      }
      final s = find.byType(Scrollable);
      await tester.drag(s.first, const Offset(0, -2000), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton).last);
      await _settle(tester);
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000), warnIfMissed: false);
    await tester.pumpAndSettle();
    FlutterError.onError = old;
    tester.view.reset();
    expect(errors, isEmpty);
  });
}
