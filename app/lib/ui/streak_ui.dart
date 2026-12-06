import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../domain/streak.dart';
import '../theme/beres_theme.dart';
import 'widgets.dart';

/// Ikon streak per tema: kelopak (Sakura), petir (Midnight), daun (Matcha).
IconData streakIcon(BeresThemeId id) => switch (id) {
  BeresThemeId.mekar => Icons.local_florist_rounded,
  BeresThemeId.tangguh => Icons.bolt_rounded,
  BeresThemeId.kalem => Icons.eco_rounded,
};

/// Chip kecil di bawah sapaan. Terisi kalau hari ini sudah ada yang beres; bergaris kalau belum.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.streak, required this.onTap});
  final Streak streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final lit = streak.activeToday;
    final fg = lit ? k.onStrong : (k.isDark ? k.primary : k.strong);
    final radius = BorderRadius.circular(k.id == BeresThemeId.tangguh ? k.controlRadius : 999);
    return Semantics(
      button: true,
      label: '${streak.count} hari beruntun${lit ? '' : '. Beresin satu tugas hari ini supaya lanjut'}',
      excludeSemantics: true,
      child: Material(
        color: lit ? k.strong : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: lit ? BorderSide.none : BorderSide(color: fg, width: 1.4),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(streakIcon(k.id), size: 17, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      lit ? '${streak.count} hari beruntun' : '${streak.count} hari, lanjutkan hari ini',
                      style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13, fontFeatures: const [FontFeature.tabularFigures()]),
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

const _inisial = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

/// Kartu streak di Saya: angka besar, 14 hari terakhir, dan aturan hari libur.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final st = store.streak;
    final active = store.activeDays;
    final today = store.today;
    final days = [for (var i = 13; i >= 0; i--) DateTime(today.year, today.month, today.day - i)];
    final ink = k.isDark ? k.primary : k.strong;
    return BeresCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${st.count}',
                style: k.display.copyWith(fontSize: 46, height: 1, color: ink, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    st.count == 0 ? 'Belum ada hari beruntun. Beresin satu tugas untuk mulai.' : 'hari beruntun',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: st.count == 0 ? 13.5 : 16, height: 1.3),
                  ),
                ),
              ),
              Icon(streakIcon(k.id), color: ink, size: 26),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    children: [
                      _Dot(
                        state: active.contains(d)
                            ? _S.active
                            : st.restDays.contains(dateOnly(d))
                            ? _S.rest
                            : d == today
                            ? _S.today
                            : _S.empty,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _inisial[d.weekday - 1],
                        style: TextStyle(fontSize: 10.5, color: d == today ? k.ink : k.muted, fontWeight: d == today ? FontWeight.w800 : FontWeight.w500),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.bedtime_outlined, size: 16, color: k.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  st.restLeftThisWeek
                      ? 'Satu hari libur per minggu tidak memutus streak. Minggu ini masih ada.'
                      : 'Hari libur minggu ini sudah terpakai. Senin depan ada lagi.',
                  style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.35),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _S { active, rest, today, empty }

class _Dot extends StatelessWidget {
  const _Dot({required this.state});
  final _S state;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    const size = 20.0;
    return switch (state) {
      _S.active => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: k.primary, shape: BoxShape.circle),
        child: Icon(streakIcon(k.id), size: 12, color: k.isDark ? k.bg : Colors.white),
      ),
      _S.rest => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: k.primary, width: 1.5),
        ),
        child: Icon(Icons.bedtime_rounded, size: 11, color: k.isDark ? k.primary : k.strong),
      ),
      _S.today => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: k.muted, width: 1.5),
        ),
      ),
      _S.empty => SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: k.line, shape: BoxShape.circle),
          ),
        ),
      ),
    };
  }
}
