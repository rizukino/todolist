import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/celebration.dart';
import 'package:beres/ui/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final theme in BeresThemeId.values) {
    for (final tab in ['Hari ini', 'Kalender', 'Tulis', 'Fokus', 'Kebiasaan', 'Saya']) {
      testWidgets('huruf 200%: ${theme.name} / $tab tidak terpotong', (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        tester.view.physicalSize = const Size(360 * 2, 740 * 2);
        tester.view.devicePixelRatio = 2;
        final now = DateTime(2026, 12, 5, 16);
        final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)
          ..loadExtras()
          ..userName = 'Salsa Nabila';
        await store.load();
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final txt = d.toString();
          final m = RegExp(r'(\S+\.dart:\d+:\d+)').allMatches(txt).map((m) => m[1]).where((x) => x!.contains('lib/ui')).take(2).join(',');
          errors.add('${d.exceptionAsString().split('\n').first} @ $m');
        };
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(360, 740), textScaler: TextScaler.linear(2)),
            child: MaterialApp(
              theme: buildTheme(theme),
              home: CelebrationLayer(child: HomeScreen(store: store)),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pumpAndSettle();
        if (tab != 'Hari ini') {
          // Tulis = tombol + di tengah (lembar tulis); Fokus dibuka dari kartu pemandangan.
          final f = switch (tab) {
            'Tulis' => find.bySemanticsLabel(RegExp(r'^Tulis (tugas|misi)$')),
            'Fokus' => find.textContaining('fokus'),
            _ => find.bySemanticsLabel(tab),
          };
          await tester.tap(f.first, warnIfMissed: false);
          await tester.pumpAndSettle();
          // gulir sampai bawah
          final s = find.byType(Scrollable);
          if (s.evaluate().isNotEmpty) {
            await tester.drag(s.first, const Offset(0, -3000));
            await tester.pumpAndSettle();
          }
        }
        FlutterError.onError = old;
        tester.view.reset();
        expect(errors, isEmpty, reason: 'huruf 200% di ${theme.name} / $tab');
      });
    }
  }
}
