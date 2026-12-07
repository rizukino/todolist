import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Hari ini: pemandangan sepertiga atas, isi digulir menutupinya, muncul lagi saat digulir balik', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    final now = DateTime(2026, 12, 5, 16);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(BeresThemeId.mekar),
        home: CelebrationLayer(child: HomeScreen(store: store)),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();

    final plan = find.text('Rencana hari ini');
    final planTop = tester.getTopLeft(plan).dy;
    expect(planTop, greaterThan(844 / 3), reason: 'rencana mulai di bawah pemandangan');
    expect(tester.getTopLeft(find.text('Selamat Sore')).dy, lessThan(120));

    // Geser dari area pemandangan (bukan tombolnya): isi ikut naik dan menutupi sapaan.
    await tester.dragFrom(const Offset(300, 200), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(plan).dy, lessThan(planTop - 200));
    expect(find.text('Selamat Sore').hitTestable(), findsNothing, reason: 'sapaan tertutup lembaran');

    await tester.dragFrom(const Offset(300, 400), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(plan).dy, closeTo(planTop, 1));
    expect(find.text('Selamat Sore').hitTestable(), findsOneWidget);

    // Tombol di atas pemandangan tetap bisa diketuk.
    await tester.tap(find.text('Mulai fokus'));
    await tester.pumpAndSettle();
    expect(find.text('Fokus'), findsWidgets);
    tester.view.reset();
  });
}
