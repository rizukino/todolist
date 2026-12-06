import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/home_screen.dart';
import 'package:beres/ui/tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('pindah tab: halaman baru bergeser masuk dari kanan, yang lama keluar ke kiri', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final now = DateTime(2026, 12, 5, 16);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.mekar),
        home: CelebrationLayer(child: HomeScreen(store: store)),
      ),
    );
    // Biarkan font bawaan selesai dimuat dulu.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    final oldX = tester.getTopLeft(find.text('Selamat Sore')).dx;

    await tester.tap(find.text('Kalender'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final month = find.descendant(of: find.byType(CalendarView), matching: find.text('Desember 2026'));
    expect(month, findsOneWidget);
    expect(tester.getTopLeft(month).dx, greaterThan(oldX + 100)); // masih di kanan
    expect(tester.getTopLeft(find.text('Selamat Sore')).dx, lessThan(oldX)); // bergeser ke kiri

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(month).dx, closeTo(oldX, 0.1));
    expect(find.text('Selamat Sore'), findsNothing);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
  });

  testWidgets('"kurangi gerakan" menyala: tab langsung berganti tanpa geser', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final now = DateTime(2026, 12, 5, 16);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600), disableAnimations: true),
        child: MaterialApp(
          theme: buildTheme(BeresThemeId.mekar),
          home: CelebrationLayer(child: HomeScreen(store: store)),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    final oldX = tester.getTopLeft(find.text('Selamat Sore')).dx;
    await tester.tap(find.text('Kalender'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getTopLeft(find.text('Desember 2026')).dx, closeTo(oldX, 0.1)); // sudah di tempat
    expect(find.text('Selamat Sore'), findsNothing);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
  });
}
