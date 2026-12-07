import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme/beres_theme.dart';
import 'celebration.dart';
import 'today.dart';
import 'wellness_ui.dart';
import 'widgets.dart';

/// Kanvas netral sebelum tema terpilih: putih, tinta gelap, garis abu. Aksennya warna tiga tema.
abstract final class _N {
  static const bg = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1F2326);
  static const line = Color(0xFFDADDE1);
  static const muted = Color(0xFF5D6369);
}

/// Tipe user → tema dan gaya bahasa yang disarankan.
const _types = [
  ('plan', 'Semua harus terencana', 'Daftar rapi, jadwal jelas, hati tenang.', Icons.event_note_rounded, BeresThemeId.kalem),
  ('flow', 'Ngalir aja', 'Yang penting jalan, satu-satu.', Icons.air_rounded, BeresThemeId.mekar),
  ('rush', 'Gas kalau udah mepet', 'Deadline itu bahan bakar.', Icons.bolt_rounded, BeresThemeId.tangguh),
];

const _moodWords = ['Berat banget', 'Kurang oke', 'Biasa aja', 'Lumayan', 'Senang banget'];

/// Kenalan dulu: nama, kesibukan, tipe, mood hari ini. Lalu tema dipilihkan sebagai hasilnya.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store});
  final BeresStore store;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _questions = 4;
  int _step = 0, _prev = 0;
  late final _name = TextEditingController(text: widget.store.userName);
  final _nameFocus = FocusNode();
  final _areas = <String>{};
  String? _type;
  int? _mood;

  /// Jeda senyum setelah pertanyaan terakhir, sebelum hasilnya muncul.
  bool _preparing = false;
  Timer? _prepTimer;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _prepTimer?.cancel();
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    if (step == _questions) {
      _reveal();
      _preparing = true;
      _prepTimer?.cancel();
      _prepTimer = Timer(context.reduceMotion ? const Duration(milliseconds: 1200) : const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _preparing = false);
      });
    }
    setState(() {
      _prev = _step;
      _step = step;
    });
  }

  /// Masuk ke layar hasil: tema dan gaya bahasa mengikuti tipe yang dipilih.
  void _reveal() {
    final store = widget.store;
    store.setName(_name.text.trim());
    final type = _types.where((t) => t.$1 == _type).firstOrNull;
    store.chooseTheme(type?.$5 ?? store.theme);
    if (_mood != null && store.moodOn(store.today) != _mood) store.setMood(store.today, _mood!);
  }

  void _enter(Offset from) {
    final store = widget.store;
    store.applyProfile(areas: _areas, type: _type);
    CelebrationLayer.of(context).burst(from, big: true);
    store.finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final forward = _step >= _prev;
    final page = switch (_step) {
      0 => _NameStep(controller: _name, focus: _nameFocus, onNext: () => _go(1)),
      1 => _AreasStep(selected: _areas, onToggle: (a) => setState(() => _areas.contains(a) ? _areas.remove(a) : _areas.add(a))),
      2 => _TypeStep(selected: _type, onPick: (t) => setState(() => _type = t)),
      3 => _MoodStep(selected: _mood, onPick: (m) => setState(() => _mood = _mood == m ? null : m)),
      _ when _preparing => _Preparing(name: widget.store.userName),
      _ => _ResultStep(store: widget.store, typeVoice: _types.where((t) => t.$1 == _type).firstOrNull?.$5, onEnter: _enter),
    };
    final pageKey = ValueKey(_preparing && _step == _questions ? -1 : _step);
    final switcher = AnimatedSwitcher(
      duration: context.motion(const Duration(milliseconds: 380)),
      switchInCurve: Motion.emphasized,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, ?cur]),
      transitionBuilder: (child, a) {
        final incoming = child.key == pageKey;
        final dx = (incoming ? 1 : -1) * (forward ? 1 : -1) * .12;
        return FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(a),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: pageKey, child: page),
    );
    if (_step == _questions) {
      return PopScope(canPop: false, onPopInvokedWithResult: (didPop, _) => didPop ? null : _go(_questions - 1), child: switcher);
    }
    final canNext = _step != 2 || _type != null;
    final nextLabel = switch (_step) {
      0 => _name.text.trim().isEmpty ? 'Lanjut tanpa nama' : 'Lanjut',
      1 => _areas.isEmpty ? 'Lewati dulu' : 'Lanjut',
      3 => _mood == null ? 'Lewati dulu' : 'Lihat hasilnya',
      _ => 'Lanjut',
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _go(_step - 1),
      child: Theme(
        data: Theme.of(context).copyWith(
          scaffoldBackgroundColor: _N.bg,
          textSelectionTheme: const TextSelectionThemeData(cursorColor: _N.ink, selectionColor: Color(0x331F2326), selectionHandleColor: _N.ink),
        ),
        child: Scaffold(
          backgroundColor: _N.bg,
          body: SafeArea(
            child: CenteredBody(
              child: Column(
                children: [
                  _TopBar(step: _step, total: _questions, onBack: _step == 0 ? null : () => _go(_step - 1), onSkip: () => _go(_questions)),
                  // Di pertanyaan tipe, gambar disembunyikan: pilihannya bicara soal gaya, bukan pemandangan.
                  AnimatedSize(
                    duration: context.motion(Motion.fast),
                    curve: Motion.emphasized,
                    child: _step == 2
                        ? const SizedBox(width: double.infinity)
                        : _OnboardScene(step: _step, name: _name.text, areas: _areas.length, type: _type, mood: _step >= 3 ? _mood : null),
                  ),
                  Expanded(child: ClipRect(child: switcher)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: _InkButton(label: nextLabel, onPressed: canNext ? () => _go(_step + 1) : null),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// Bagian bersama
// ======================================================================

/// Pemandangan yang terbentuk sambil kenalan: nama muncul di langit, tiap kesibukan menumbuhkan satu elemen,
/// tipe mengganti dunianya (terencana ke Matcha, ngalir ke Sakura, mepet ke Midnight), mood mengatur cuaca,
/// dan matahari naik setiap langkah. Mengecil saat ruangnya sempit (keyboard terbuka).
class _OnboardScene extends StatelessWidget {
  const _OnboardScene({required this.step, required this.name, required this.areas, required this.type, required this.mood});
  final int step, areas;
  final String name;
  final String? type;
  final int? mood;

  @override
  Widget build(BuildContext context) {
    final id = _types.where((t) => t.$1 == type).firstOrNull?.$5 ?? BeresThemeId.kalem;
    final k = BeresTokens.forId(id);
    final first = name.trim().split(RegExp(r'\s+')).first;
    final mq = MediaQuery.of(context);
    final room = mq.size.height - mq.viewInsets.bottom - mq.padding.vertical;
    final h = (room * .19).clamp(64.0, 148.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: context.motion(Motion.fast),
          curve: Motion.emphasized,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(max(16, k.radius))),
          child: AnimatedSwitcher(
            duration: context.motion(const Duration(milliseconds: 700)),
            switchInCurve: Curves.easeOut,
            layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, ?cur]),
            child: Theme(
              key: ValueKey(id),
              data: buildTheme(id),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LivingScene(progress: .12 + step * .2, mood: mood, done: areas),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 12,
                    child: AnimatedSwitcher(
                      duration: context.motion(Motion.fast),
                      child: first.isEmpty
                          ? const SizedBox.shrink()
                          : FittedBox(
                              key: const ValueKey('nama'),
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topLeft,
                              child: Text('Hai, $first', maxLines: 1, style: k.display.copyWith(fontSize: 26, height: 1.05, color: k.ink)),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.step, required this.total, required this.onBack, required this.onSkip});
  final int step, total;
  final VoidCallback? onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: onBack == null
                ? null
                : IconButton(
                    tooltip: 'Kembali',
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, color: _N.ink),
                  ),
          ),
          // Empat ruas: berapa pertanyaan yang sudah lewat.
          Expanded(
            child: Semantics(
              label: 'Pertanyaan ${step + 1} dari $total',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 0; i < total; i++)
                    Expanded(
                      child: Container(
                        height: 6,
                        margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                        decoration: BoxDecoration(color: _N.line, borderRadius: BorderRadius.circular(99)),
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: context.motion(Motion.slide),
                          curve: Motion.emphasized,
                          widthFactor: i <= step ? 1 : 0,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(color: _N.ink, borderRadius: BorderRadius.circular(99)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(foregroundColor: _N.muted, minimumSize: const Size(64, 44)),
            child: const Text('Lewati', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _InkButton extends StatelessWidget {
  const _InkButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _N.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _N.line,
          disabledForegroundColor: _N.muted,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        child: AnimatedSwitcher(
          duration: context.motion(Motion.fast),
          child: Text(label, key: ValueKey(label)),
        ),
      ),
    );
  }
}

/// Pertanyaan besar rata kiri dengan satu kalimat penjelas.
class _Question extends StatelessWidget {
  const _Question(this.title, this.helper);
  final String title, helper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 34, height: 1.08, fontWeight: FontWeight.w800, letterSpacing: -1.1, color: _N.ink),
          ),
        ),
        const SizedBox(height: 10),
        Text(helper, style: const TextStyle(fontSize: 15, height: 1.4, color: _N.muted)),
      ],
    );
  }
}

class _StepScroll extends StatelessWidget {
  const _StepScroll({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(24, 28, 24, 16), children: children);
  }
}

// ======================================================================
// 1. Nama
// ======================================================================

class _NameStep extends StatelessWidget {
  const _NameStep({required this.controller, required this.focus, required this.onNext});
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        const _Question('Hai! Mau dipanggil siapa?', 'Biar sapaan tiap pagi pas buat kamu. Boleh nama panggilan.'),
        const SizedBox(height: 28),
        TextField(
          controller: controller,
          focusNode: focus,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => onNext(),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: _N.ink, letterSpacing: -.4),
          decoration: const InputDecoration(
            hintText: 'Nama kamu',
            counterText: '',
            hintStyle: TextStyle(color: Color(0xFF6E747A), fontWeight: FontWeight.w600),
            contentPadding: EdgeInsets.symmetric(vertical: 8),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _N.line, width: 2)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _N.ink, width: 2.5)),
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// 2. Kesibukan (stiker)
// ======================================================================

class _AreasStep extends StatelessWidget {
  const _AreasStep({required this.selected, required this.onToggle});
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final full = selected.length >= 3;
    final palette = [for (final id in BeresThemeId.values) BeresTokens.forId(id)];
    return _StepScroll(
      children: [
        const _Question('Lagi sibuk ngurusin apa aja?', 'Pilih sampai tiga. Pemandanganmu ikut tumbuh dari sini.'),
        const SizedBox(height: 26),
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            for (final (i, e) in BeresStore.profileAreas.entries.indexed)
              _Sticker(
                label: e.value.$1,
                icon: areaIcons[e.key]!,
                selected: selected.contains(e.key),
                enabled: !full || selected.contains(e.key),
                tilt: (i.isEven ? -1 : 1) * (2.0 + i % 3),
                fill: palette[i % 3].strong,
                onFill: palette[i % 3].onStrong,
                onTap: () => onToggle(e.key),
              ),
          ],
        ),
        const SizedBox(height: 16),
        AnimatedOpacity(
          duration: context.motion(Motion.fast),
          opacity: full ? 1 : 0,
          child: Semantics(
            liveRegion: true,
            child: Text(full ? 'Udah tiga. Lepas salah satu kalau mau ganti.' : '', style: TextStyle(color: _N.muted, fontSize: 13.5)),
          ),
        ),
      ],
    );
  }
}

/// Stiker tebal: garis tinta 2px; saat dipilih terisi warna tema, sedikit miring, dan meletup.
class _Sticker extends StatelessWidget {
  const _Sticker({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.tilt,
    required this.fill,
    required this.onFill,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected, enabled;
  final double tilt;
  final Color fill, onFill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? onFill : (enabled ? _N.ink : _N.muted);
    void tap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      hint: enabled ? null : 'Udah pilih tiga',
      onTap: enabled ? tap : null,
      excludeSemantics: true,
      child: AnimatedRotation(
        duration: context.motion(Motion.slide),
        curve: Motion.spring,
        turns: selected ? tilt / 360 : 0,
        child: AnimatedScale(
          duration: context.motion(Motion.slide),
          curve: Motion.spring,
          scale: selected ? 1.06 : 1,
          // Isian di Material sendiri, supaya riak dan tanda fokus keyboard tetap terlihat di atasnya.
          child: Material(
            color: selected ? fill : _N.bg,
            shape: StadiumBorder(side: BorderSide(color: selected ? fill : (enabled ? _N.ink : _N.line), width: 2)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? tap : null,
              focusColor: (selected ? onFill : _N.ink).withValues(alpha: .16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: fg),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// 3. Tipe
// ======================================================================

class _TypeStep extends StatelessWidget {
  const _TypeStep({required this.selected, required this.onPick});
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final idx = _types.indexWhere((t) => t.$1 == selected);
    final ts = MediaQuery.textScalerOf(context);
    // Huruf besar membuat judul dan penjelas membungkus jadi beberapa baris: baris ikut meninggi.
    final f = ts.scale(1);
    final rowH = f <= 1.15 ? 84.0 : 84 + (f - 1) * 150;
    const gap = 10.0;
    return _StepScroll(
      children: [
        const _Question('Kamu tipe yang mana?', 'Ini nentuin cara Beres ngajak kamu ngobrol. Bisa diganti nanti.'),
        const SizedBox(height: 26),
        SizedBox(
          height: rowH * 3 + gap * 2,
          child: Stack(
            children: [
              for (var i = 0; i < 3; i++)
                Positioned(
                  top: (rowH + gap) * i,
                  left: 0,
                  right: 0,
                  height: rowH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _N.line, width: 2),
                    ),
                  ),
                ),
              // Bayangan tinta meluncur ke pilihan.
              AnimatedPositioned(
                duration: context.motion(Motion.slide),
                curve: Motion.spring,
                top: (rowH + gap) * max(0, idx),
                left: 0,
                right: 0,
                height: rowH,
                child: AnimatedOpacity(
                  duration: context.motion(Motion.fast),
                  opacity: idx < 0 ? 0 : 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: _N.ink, borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
              for (final (i, t) in _types.indexed)
                Positioned(
                  top: (rowH + gap) * i,
                  left: 0,
                  right: 0,
                  height: rowH,
                  child: Semantics(
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    checked: i == idx,
                    label: '${t.$2}. ${t.$3}',
                    excludeSemantics: true,
                    onTap: () => onPick(t.$1),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        focusColor: (i == idx ? Colors.white : _N.ink).withValues(alpha: .16),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onPick(t.$1);
                        },
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: i == idx ? Colors.white : _N.ink),
                          duration: context.motion(Motion.fast),
                          builder: (_, c, _) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Row(
                              children: [
                                Icon(t.$4, size: 28, color: c),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.$2,
                                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c, letterSpacing: -.2),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(t.$3, style: TextStyle(fontSize: 14, height: 1.3, color: i == idx ? const Color(0xFFE3E6E9) : _N.muted)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// 4. Mood
// ======================================================================

class _MoodStep extends StatelessWidget {
  const _MoodStep({required this.selected, required this.onPick});
  final int? selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        const _Question('Gimana mood kamu hari ini?', 'Beres nyatet mood harianmu. Polanya kelihatan nanti di Saya.'),
        const SizedBox(height: 36),
        LayoutBuilder(
          builder: (context, box) {
            final slot = box.maxWidth / 5;
            final d = min(60.0, slot - 4);
            return SizedBox(
              height: d,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedPositioned(
                    duration: context.motion(Motion.slide),
                    curve: Motion.spring,
                    left: slot * ((selected ?? 3) - 1) + (slot - d) / 2,
                    top: 0,
                    width: d,
                    height: d,
                    child: AnimatedOpacity(
                      duration: context.motion(Motion.fast),
                      opacity: selected == null ? 0 : 1,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(color: _N.ink, shape: BoxShape.circle),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected == i,
                            label: _moodWords[i - 1],
                            excludeSemantics: true,
                            onTap: () => onPick(i),
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkResponse(
                                radius: 32,
                                focusColor: (selected == i ? Colors.white : _N.ink).withValues(alpha: .2),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onPick(i);
                                },
                                child: Center(
                                  child: TweenAnimationBuilder<Color?>(
                                    tween: ColorTween(end: selected == i ? Colors.white : _N.ink),
                                    duration: context.motion(Motion.fast),
                                    builder: (_, c, _) => Icon(moodIcons[i - 1], size: 36, color: c),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Center(
          child: AnimatedSwitcher(
            duration: context.motion(Motion.fast),
            child: Text(
              selected == null ? 'Ketuk wajah yang paling pas' : _moodWords[selected! - 1],
              key: ValueKey(selected),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: selected == null ? _N.muted : _N.ink),
            ),
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// Hasil: tema dipilihkan
// ======================================================================

/// Sesudah kenalan: "Halo, Salsa," dan senyum yang menutup jadi titik, melompati kedua mata,
/// lalu tersenyum lagi dari kanan. Warnanya sudah memakai tema hasil kenalan.
class _Preparing extends StatelessWidget {
  const _Preparing({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final first = name.trim().split(RegExp(r'\s+')).first;
    final ink = k.isDark ? k.primary : k.strong;
    return Material(
      color: k.bg,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 56, 28, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(first.isEmpty ? 'Halo!' : 'Halo, $first,', style: k.display.copyWith(fontSize: 40, height: 1.05, color: k.ink)),
                    ),
                    const SizedBox(height: 8),
                    Text('Tunggu sebentar, Beres lagi menyiapkan duniamu.', style: TextStyle(fontSize: 15.5, height: 1.4, color: k.muted)),
                    SizedBox(height: max(72, box.maxHeight * .16)),
                    Center(
                      child: Semantics(
                        label: 'Sedang menyiapkan',
                        child: SizedBox(width: 112, height: 112, child: SmileLoader(color: ink)),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Center(child: _Dots(color: ink.withValues(alpha: .75))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "menyiapkan" dengan satu sampai tiga titik yang bergantian; diam kalau gerakan dikurangi.
class _Dots extends StatefulWidget {
  const _Dots({required this.color});
  final Color color;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> {
  Timer? _t;
  int _n = 3;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _t?.cancel();
    if (!context.reduceMotion) {
      _t = Timer.periodic(const Duration(milliseconds: 400), (_) => setState(() => _n = _n % 3 + 1));
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text.rich(
      TextSpan(
        text: 'menyiapkan',
        children: [
          TextSpan(text: '.' * _n),
          TextSpan(
            text: '.' * (3 - _n),
            style: const TextStyle(color: Colors.transparent),
          ),
        ],
      ),
      style: TextStyle(color: widget.color, fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: .3),
    ),
  );
}

/// Senyum yang memuat: mulut menutup ke kiri jadi titik, titiknya melompati kedua mata ke kanan,
/// lalu mulut digambar lagi dari kanan. Satu putaran 1,6 detik. Senyum diam kalau gerakan dikurangi.
class SmileLoader extends StatefulWidget {
  const SmileLoader({super.key, required this.color});
  final Color color;

  @override
  State<SmileLoader> createState() => _SmileLoaderState();
}

class _SmileLoaderState extends State<SmileLoader> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _c
        ..stop()
        ..value = .9; // senyum penuh
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(painter: SmilePainter(_c.value, widget.color)),
  );
}

class SmilePainter extends CustomPainter {
  SmilePainter(this.t, this.color);

  /// Posisi dalam satu putaran, 0..1.
  final double t;
  final Color color;

  /// Ujung mulut sejajar mata: dari sedikit di atas kanan, melengkung ke bawah, sampai sedikit di atas kiri.
  static const _lift = .3;

  @override
  void paint(Canvas c, Size s) {
    final r = s.shortestSide * .42;
    final o = s.center(Offset.zero).translate(0, -r * .05);
    final stroke = r * .13;
    final eyeY = o.dy - r * sin(_lift);
    final slot = r * cos(_lift); // titik ujung mulut di kiri dan kanan
    final eye = slot / 3; // tiga titik berjarak sama: ujung, mata, mata
    final dotR = stroke * .62;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;
    c.drawCircle(Offset(o.dx - eye, eyeY), dotR, fill);
    c.drawCircle(Offset(o.dx + eye, eyeY), dotR, fill);

    double ease(double a, double b) => Curves.easeInOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
    const start = -_lift, end = pi + _lift, full = end - start;
    final rect = Rect.fromCircle(center: o, radius: r);
    if (t < .3) {
      // Menutup: ekor kanan menyusul ke ujung kiri.
      final from = start + full * ease(0, .3);
      final sweep = max(.001, end - from);
      c.drawArc(rect, from, sweep, false, pen);
    } else if (t < .52) {
      // Titik melompati kedua mata, dari kiri ke kanan.
      final p = ease(.3, .52);
      final x = o.dx - slot + 2 * slot * p;
      final y = eyeY - sin(p * pi) * r * .42;
      c.drawCircle(Offset(x, y), stroke / 2, fill);
    } else if (t < .82) {
      // Tersenyum lagi: digambar dari kanan, melengkung ke bawah, sampai kiri.
      final sweep = max(.001, full * ease(.52, .82));
      c.drawArc(rect, start, sweep, false, pen);
    } else {
      c.drawArc(rect, start, full, false, pen);
    }
  }

  @override
  bool shouldRepaint(SmilePainter o) => o.t != t || o.color != color;
}

class _ResultStep extends StatefulWidget {
  const _ResultStep({required this.store, required this.typeVoice, required this.onEnter});
  final BeresStore store;
  final BeresThemeId? typeVoice;
  final void Function(Offset from) onEnter;

  @override
  State<_ResultStep> createState() => _ResultStepState();
}

class _ResultStepState extends State<_ResultStep> {
  late final _pages = PageController(viewportFraction: .86, initialPage: widget.store.theme.index);
  final _cta = GlobalKey();
  bool _jumping = false; // abaikan halaman yang dilewati saat melompat lewat segmen

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _choose(BeresThemeId id) {
    final store = widget.store;
    if (store.theme == id) return;
    store.chooseTheme(id);
    // Gaya bahasa tetap ikut tipe yang dipilih; tema hanya mengubah tampilan.
    if (widget.typeVoice != null) store.setVoice(widget.typeVoice!);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final store = widget.store;
    final picked = widget.typeVoice != null;
    final first = store.userName.trim().split(RegExp(r'\s+')).first;
    return Scaffold(
      backgroundColor: k.bg,
      body: SafeArea(
        child: CenteredBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 28, bottom: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            picked ? 'Kayaknya kamu cocok sama' : 'Pilih ruangmu',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: k.muted),
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: AnimatedSwitcher(
                              duration: context.motion(const Duration(milliseconds: 420)),
                              switchInCurve: Motion.emphasized,
                              layoutBuilder: (cur, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, ?cur]),
                              transitionBuilder: (c, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a),
                                  child: c,
                                ),
                              ),
                              child: Text(
                                store.theme.label,
                                key: ValueKey(store.theme),
                                style: k.display.copyWith(fontSize: k.id == BeresThemeId.tangguh ? 72 : 60, height: 1.05, color: k.ink),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 250,
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (i) {
                          if (!_jumping) _choose(BeresThemeId.values[i]);
                        },
                        children: [for (final id in BeresThemeId.values) _SceneCard(id: id, active: id == store.theme)],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Segmented<BeresThemeId>(
                            values: BeresThemeId.values,
                            labels: [for (final id in BeresThemeId.values) id.label],
                            selected: store.theme,
                            onChanged: (id) {
                              _choose(id);
                              _jumping = true;
                              _pages
                                  .animateToPage(id.index, duration: context.motion(Motion.slide) + const Duration(milliseconds: 1), curve: Motion.emphasized)
                                  .whenComplete(() => _jumping = false);
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            store.theme.blurb,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: k.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Beres bakal ngobrol dengan gaya ${store.voice.voiceLabel.toLowerCase()}. Tema dan gaya bahasa bisa diganti kapan aja di Saya.',
                            style: TextStyle(fontSize: 14, height: 1.4, color: k.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: FilledButton(
                  key: _cta,
                  style: FilledButton.styleFrom(
                    backgroundColor: k.strong,
                    foregroundColor: k.onStrong,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  onPressed: () {
                    final box = _cta.currentContext?.findRenderObject() as RenderBox?;
                    widget.onEnter(box == null ? Offset.zero : box.localToGlobal(box.size.center(Offset.zero)));
                  },
                  child: Text(first.isEmpty ? 'Masuk ke Beres' : 'Yuk masuk, $first'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pemandangan tema; matahari (bulan di Midnight) terbit saat kartunya jadi pilihan.
class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.id, required this.active});
  final BeresThemeId id;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = BeresTokens.forId(id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Semantics(
        label: 'Pemandangan tema ${id.label}',
        image: true,
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(max(16, t.radius)),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: active ? .8 : .15),
            duration: context.motion(const Duration(milliseconds: 1600)),
            curve: Motion.emphasized,
            builder: (_, v, _) => CustomPaint(painter: LandscapePainter(t, progress: v)),
          ),
        ),
      ),
    );
  }
}
