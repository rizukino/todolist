import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/beres_theme.dart';
import 'tea.dart';

/// Satu putaran: tarik 4 detik, tahan 2, hembuskan 6. Sepuluh putaran = 2 menit.
const breathPhases = [('Tarik napas', 4), ('Tahan', 2), ('Hembuskan', 6)];
const breathRounds = 10;
const _cycle = 12;

/// Fase pada detik ke-[sec] dalam satu putaran: (indeks fase, sisa detik fase, napas 0..1).
(int, int, double) breathAt(double sec) {
  final s = sec % _cycle;
  if (s < 4) return (0, (4 - s).ceil(), Curves.easeInOut.transform(s / 4));
  if (s < 6) return (1, (6 - s).ceil(), 1);
  return (2, (_cycle - s).ceil(), 1 - Curves.easeInOut.transform((s - 6) / 6));
}

Future<void> openBreathing(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BreathingScreen()));

/// Jeda napas 2 menit: uap teh membesar saat tarik napas dan mengecil saat menghembuskan.
/// Dengan "kurangi gerakan", hanya teks fase dan hitungan detik yang berubah.
class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(
          vsync: this,
          duration: const Duration(seconds: _cycle * breathRounds),
        )
        ..addListener(_tick)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) setState(() {});
        });
  int _phase = -1;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  void _tick() {
    final (p, _, _) = breathAt(_c.value * _cycle * breathRounds);
    if (p != _phase) {
      _phase = p;
      HapticFeedback.lightImpact();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final still = context.reduceMotion;
    final sec = _c.value * _cycle * breathRounds;
    final finished = _c.isCompleted;
    final (phase, left, breath) = breathAt(sec);
    final round = min(breathRounds, sec ~/ _cycle + 1);
    final label = finished ? 'Selesai' : breathPhases[phase].$1;
    return Scaffold(
      backgroundColor: k.bg,
      appBar: AppBar(
        backgroundColor: k.bg,
        leading: IconButton(tooltip: 'Tutup', icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: const Text('Jeda napas'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: 4),
                    Column(
                      children: [
                        ExcludeSemantics(
                          child: SizedBox(
                            width: 220,
                            height: 260,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: SizedBox(
                                width: 200,
                                height: 200,
                                child: CustomPaint(
                                  painter: TeaCupPainter(
                                    k,
                                    level: .62,
                                    t: still ? 0 : sec / 6,
                                    // Diam di tengah kalau gerakan dikurangi; tetap ada uapnya supaya cangkirnya hidup.
                                    breath: still ? .5 : (finished ? .3 : breath),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          liveRegion: true,
                          label: finished ? 'Jeda napas selesai' : '$label, $left detik',
                          excludeSemantics: true,
                          child: Column(
                            children: [
                              Text(
                                label,
                                textAlign: TextAlign.center,
                                style: k.display.copyWith(fontSize: 34, color: k.ink, height: 1.1),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                finished ? 'Lanjut pelan-pelan, ya.' : '$left',
                                style: TextStyle(
                                  fontSize: finished ? 16 : 28,
                                  fontWeight: FontWeight.w700,
                                  color: finished ? k.muted : _strong(k),
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(finished ? '10 putaran, 2 menit' : 'Putaran $round dari $breathRounds', style: TextStyle(color: k.muted, fontSize: 13.5)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: finished ? k.strong : k.surface,
                          foregroundColor: finished ? k.onStrong : k.ink,
                          side: finished ? null : BorderSide(color: k.line),
                          minimumSize: const Size(44, 52),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        // Berhenti di tengah bukan kegagalan: kalimatnya sama ringannya.
                        child: Text(finished ? 'Kembali' : 'Cukup dulu'),
                      ),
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

Color _strong(BeresTokens k) => k.isDark ? k.primary : k.strong;
