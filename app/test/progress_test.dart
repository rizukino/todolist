import 'package:beres/theme/beres_theme.dart';
import 'package:beres/ui/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _show(WidgetTester tester, BeresThemeId theme, BeresThemeId voice) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(theme, voice: voice),
      home: const Scaffold(body: ProgressSignature(done: 1, total: 5)),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tampilan Mekar dengan gaya bahasa laki-laki tetap menyebut jumlahnya', (tester) async {
    await _show(tester, BeresThemeId.mekar, BeresThemeId.tangguh);
    expect(find.text('1 dari 5 misi tuntas'), findsOneWidget);
  });

  testWidgets('tampilan Tangguh tidak mengulang angka yang sudah ditulis besar', (tester) async {
    await _show(tester, BeresThemeId.tangguh, BeresThemeId.mekar);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('dari 5 beres. Pelan-pelan, yang penting jalan.'), findsOneWidget);
  });
}
