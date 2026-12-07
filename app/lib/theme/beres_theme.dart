import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../domain/task.dart';

/// Gerak yang sama dengan Ritme HR.
abstract final class Motion {
  static const emphasized = Cubic(0.2, 0.8, 0.2, 1);
  static const fast = Duration(milliseconds: 320);
  static const push = Duration(milliseconds: 420);
  static const slide = Duration(milliseconds: 450);

  /// Pegas dengan sedikit pantulan: cubic-bezier(.32,1.32,.5,1) dari Ritme HR.
  static const spring = Cubic(0.32, 1.32, 0.5, 1);
}

/// Setelan "kurangi gerakan" dari sistem (atau prefers-reduced-motion di browser).
bool get systemReducesMotion => WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

extension ReduceMotion on BuildContext {
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// [d], atau langsung (tanpa gerak) kalau user menyalakan "kurangi gerakan".
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;
}

/// Halaman baru masuk dari kanan dengan fade; halaman di bawahnya sedikit memudar.
class _PushTransitions extends PageTransitionsBuilder {
  const _PushTransitions();

  @override
  Duration get transitionDuration => Motion.push;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
    if (context.reduceMotion) return child;
    final inA = CurvedAnimation(parent: a, curve: Motion.emphasized, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: .6).animate(CurvedAnimation(parent: b, curve: Curves.easeOut)),
      child: SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(inA),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: const Interval(0, .6)),
          child: child,
        ),
      ),
    );
  }
}

/// Tiga tema Beres. Nilainya mengikuti DESIGN.md.
enum BeresThemeId {
  mekar('Sakura', 'Pink lembut dan kelopak bunga', 'Hangat'),
  tangguh('Midnight', 'Biru malam dengan aksen oranye', 'Lugas'),
  kalem('Matcha', 'Hijau teh dan krem yang tenang', 'Tenang');

  const BeresThemeId(this.label, this.blurb, this.voiceLabel);

  /// Nama tema yang dilihat user. Id enum (mekar/tangguh/kalem) tetap supaya pilihan tersimpan tidak hilang.
  final String label;
  final String blurb;

  /// Nama gaya bahasa padanan tema ini (dipakai di setelan Gaya bahasa).
  final String voiceLabel;
}

/// Paket token satu tema. Semua widget membaca warna, bentuk, dan huruf dari sini.
@immutable
class BeresTokens extends ThemeExtension<BeresTokens> {
  const BeresTokens({
    required this.id,
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.strong,
    required this.onStrong,
    required this.accent,
    required this.tertiary,
    required this.line,
    required this.late,
    required this.radius,
    required this.checkRadius,
    required this.pill,
    required this.display,
    BeresThemeId? voice,
  }) : voice = voice ?? id;

  final BeresThemeId id;

  /// Gaya bahasa (misi/tugas, kalimat penyemangat). Dipilih user terpisah dari tema.
  final BeresThemeId voice;
  final Color bg, surface, ink, muted, primary, strong, onStrong, accent, tertiary, line, late;

  /// Sudut kartu.
  final double radius;

  /// Sudut kotak centang (Mekar bulat penuh).
  final double checkRadius;

  /// Tombol, chip, dan segmen berbentuk pil (bukan untuk Tangguh).
  final bool pill;

  /// Gaya huruf judul layar; isi selalu Plus Jakarta Sans.
  final TextStyle display;

  bool get isDark => id == BeresThemeId.tangguh;
  double get controlRadius => pill ? 999 : radius;
  double get tileRadius => radius * .7;

  Color listColor(ListColor c) => switch (c) {
    ListColor.primary => primary,
    ListColor.accent => accent,
    ListColor.tertiary => tertiary,
    ListColor.muted => muted,
  };

  static BeresTokens of(BuildContext context) => Theme.of(context).extension<BeresTokens>()!;

  static BeresTokens forId(BeresThemeId id) => switch (id) {
    BeresThemeId.mekar => BeresTokens(
      id: id,
      bg: const Color(0xFFFFF4F3),
      surface: Colors.white,
      ink: const Color(0xFF4A1F3D),
      muted: const Color(0xFF86637A),
      primary: const Color(0xFFE5527A),
      strong: const Color(0xFFCC3762),
      onStrong: Colors.white,
      accent: const Color(0xFFFFC2A1),
      tertiary: const Color(0xFFCDB8F0),
      line: const Color(0xFFF6DDE3),
      late: const Color(0xFFCC3762),
      radius: 22,
      checkRadius: 999,
      pill: true,
      display: GoogleFonts.fraunces(fontWeight: FontWeight.w600, fontSize: 36.8, height: 1), // instance SOFT 100, WONK 1 dibundel di assets/fonts
    ),
    BeresThemeId.tangguh => BeresTokens(
      id: id,
      bg: const Color(0xFF0E1729),
      surface: const Color(0xFF17233B),
      ink: const Color(0xFFEAF0F8),
      muted: const Color(0xFF9AA9C2),
      primary: const Color(0xFF3C8CFF),
      strong: const Color(0xFF3C8CFF),
      onStrong: const Color(0xFF0E1729),
      accent: const Color(0xFFFF7A1A),
      tertiary: const Color(0xFF7FD1C7),
      line: const Color(0xFF26344F),
      late: const Color(0xFFFF7A1A),
      radius: 6,
      checkRadius: 3,
      pill: false,
      display: GoogleFonts.barlowCondensed(fontWeight: FontWeight.w700, fontSize: 44, height: 1),
    ),
    // Matcha: krem daun teh, hijau hutan untuk tombol dan teks tegas, sage untuk bidang tenang.
    BeresThemeId.kalem => BeresTokens(
      id: id,
      bg: const Color(0xFFF2EEE6),
      surface: const Color(0xFFFBF9F4),
      ink: const Color(0xFF1C2A21),
      muted: const Color(0xFF586459),
      primary: const Color(0xFF3F6B4E),
      strong: const Color(0xFF23402F),
      onStrong: const Color(0xFFF4F1EA),
      accent: const Color(0xFFE6A566),
      tertiary: const Color(0xFFC9D4C0),
      line: const Color(0xFFE1DCD0),
      late: const Color(0xFF8A5A12),
      radius: 20,
      checkRadius: 999,
      pill: true,
      display: GoogleFonts.gloock(fontWeight: FontWeight.w400, fontSize: 36, height: 1.06, letterSpacing: -0.4),
    ),
  };

  @override
  BeresTokens copyWith({BeresThemeId? voice, Color? ink, Color? muted}) => BeresTokens(
    id: id,
    voice: voice ?? this.voice,
    bg: bg,
    surface: surface,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    primary: primary,
    strong: strong,
    onStrong: onStrong,
    accent: accent,
    tertiary: tertiary,
    line: line,
    late: late,
    radius: radius,
    checkRadius: checkRadius,
    pill: pill,
    display: display,
  );

  @override
  BeresTokens lerp(BeresTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final pick = t < .5 ? this : other;
    return BeresTokens(
      id: pick.id,
      voice: other.voice,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      primary: c(primary, other.primary),
      strong: c(strong, other.strong),
      onStrong: c(onStrong, other.onStrong),
      accent: c(accent, other.accent),
      tertiary: c(tertiary, other.tertiary),
      line: c(line, other.line),
      late: c(late, other.late),
      radius: radius + (other.radius - radius) * t,
      checkRadius: pick.checkRadius,
      pill: pick.pill,
      display: pick.display,
    );
  }
}

/// [voice] = gaya bahasa pilihan user; tanpa itu ikut tema.
ThemeData buildTheme(BeresThemeId id, {BeresThemeId? voice}) {
  final k = BeresTokens.forId(id).copyWith(voice: voice);
  final base = ThemeData(
    brightness: k.isDark ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: k.primary,
      brightness: k.isDark ? Brightness.dark : Brightness.light,
      primary: k.strong,
      onPrimary: k.onStrong,
      surface: k.bg,
      onSurface: k.ink,
    ),
    scaffoldBackgroundColor: k.bg,
    splashFactory: kIsWeb ? InkRipple.splashFactory : InkSparkle.splashFactory, // shader sparkle tidak ikut di versi web
  );
  final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(bodyColor: k.ink, displayColor: k.ink);
  return base.copyWith(
    textTheme: text,
    extensions: [k],
    textSelectionTheme: TextSelectionThemeData(cursorColor: k.primary, selectionColor: k.primary.withValues(alpha: .3), selectionHandleColor: k.primary),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: k.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: k.bg, fontWeight: FontWeight.w600),
      actionTextColor: k.isDark ? const Color(0xFF0B4DB8) : k.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.tileRadius)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _PushTransitions(),
        TargetPlatform.iOS: _PushTransitions(),
        TargetPlatform.macOS: _PushTransitions(),
        TargetPlatform.linux: _PushTransitions(),
        TargetPlatform.windows: _PushTransitions(),
        TargetPlatform.fuchsia: _PushTransitions(),
      },
    ),
    datePickerTheme: DatePickerThemeData(backgroundColor: k.surface),
    timePickerTheme: TimePickerThemeData(backgroundColor: k.surface),
  );
}
