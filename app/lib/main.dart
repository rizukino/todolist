import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'audio/ambient.dart';
import 'data/repository.dart';
import 'data/store.dart';
import 'platform/home_widget.dart';
import 'platform/notify.dart';
import 'platform/steps.dart';
import 'platform/weather.dart';
import 'theme/beres_theme.dart';
import 'ui/celebration.dart';
import 'ui/home_screen.dart';
import 'ui/onboarding_screen.dart';

/// Isi lewat --dart-define. Tanpa keduanya data disimpan di perangkat (LocalRepository).
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Ambient.backendFactory = platformAmbientBackend;
  GoogleFonts.config.allowRuntimeFetching = false; // font dibundel, aplikasi tetap rapi saat offline
  final prefs = SharedPreferencesAsync();

  // Kalau penyimpanan browser tidak tersedia (misal dalam frame tertutup), tetap jalan di memori.
  TaskRepository repo = FallbackRepository(LocalRepository(prefs), InMemoryRepository());
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseAnonKey);
      final client = Supabase.instance.client;
      repo = SyncedRepository(SupabaseRepository(client), prefs);
      // Sementara: akun anonim. Login Google/Apple/email menyusul dan ditautkan ke akun ini.
      if (client.auth.currentUser == null) {
        try {
          await client.auth.signInAnonymously().timeout(const Duration(seconds: 10));
        } catch (_) {
          // Offline saat pertama buka: SyncedRepository tetap memakai cache/antrean lokal, login dicoba lagi saat tersambung.
        }
      }
    } catch (_) {
      // Inisialisasi Supabase gagal: tetap jalan dengan data di perangkat.
    }
  }

  final store = BeresStore(repo, persist: (k, v) => prefs.setString(k, v).catchError((_) {}));
  Future<String?> read(String k) => prefs.getString(k).catchError((_) => null);
  final themes = BeresThemeId.values.asNameMap();
  final theme = themes[await read('theme')] ?? BeresThemeId.mekar;
  store
    ..theme = theme
    // Sebelum ada setelan gaya bahasa, gaya bahasa sama dengan tema yang dipilih saat onboarding.
    ..voice = themes[await read('gender')] ?? theme
    ..onboarded = await read('onboarded') == 'true'
    ..userName = await read('name') ?? ''
    ..loadFocusAudio(await read('focus_audio'))
    ..loadCare(await read('care_v1'))
    ..loadWeather(await read('weather_v1'))
    ..loadExtras(
      habitsClean: await read('habits_clean') == 'true',
      habitsJson: await read('habits_v1'),
      focusJson: await read('focus_v1'),
      moodsJson: await read('moods_v1'),
      bodyJson: await read('body_v1'),
      dismissJson: await read('dismiss_v1'),
      stepsJson: await read('steps_v1'),
    );
  runApp(BeresApp(store: store));
  await store.load();
  HomeWidgetSync(store); // widget layar utama Android; di platform lain tidak melakukan apa-apa
  StepSync(store); // langkah kaki dari sensor Android, hanya kalau user menyalakannya
  WeatherSync(store); // cuaca asli untuk pemandangan, kalau user menyalakannya
  NotifySync(store); // notifikasi pengingat tugas dan pengingat badan (Android)
}

class BeresApp extends StatelessWidget {
  const BeresApp({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'Beres',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(store.theme, voice: store.voice),
      themeAnimationDuration: systemReducesMotion ? Duration.zero : const Duration(milliseconds: 500),
      builder: (context, child) => CelebrationLayer(child: child!),
      // Ganti layar ala Ritme HR: isi baru muncul dengan fade + sedikit membesar, yang lama memudar cepat.
      home: AnimatedSwitcher(
        duration: systemReducesMotion ? Duration.zero : const Duration(milliseconds: 520),
        reverseDuration: systemReducesMotion ? Duration.zero : const Duration(milliseconds: 180),
        switchInCurve: Motion.emphasized,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(a), child: child),
        ),
        child: !store.loaded
            ? const Scaffold(key: ValueKey('memuat'))
            : store.onboarded
            ? HomeScreen(key: const ValueKey('home'), store: store)
            : OnboardingScreen(key: const ValueKey('onboarding'), store: store),
      ),
    ),
  );
}
