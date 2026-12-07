import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/beres_theme.dart';
import '../theme/copy.dart';

/// Kartu datar: tanpa bayangan, dipisah dengan tona dan garis 1px.
class BeresCard extends StatelessWidget {
  const BeresCard({super.key, required this.child, this.padding = const EdgeInsets.all(12), this.radius});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: k.surface,
        border: Border.all(color: k.line),
        borderRadius: BorderRadius.circular(radius ?? k.radius),
      ),
      // Material bening supaya efek ketuk ListTile/InkWell di dalam kartu terlihat.
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// Kotak centang berbentuk sesuai tema, dengan haptic.
class BeresCheck extends StatelessWidget {
  const BeresCheck({super.key, required this.value, required this.onChanged, required this.label, this.size = 24});
  final bool value;
  final ValueChanged<Offset> onChanged; // posisi global, untuk selebrasi
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Semantics(
      checked: value,
      label: label,
      button: true,
      child: InkResponse(
        radius: size,
        onTap: () {
          HapticFeedback.lightImpact();
          final box = context.findRenderObject() as RenderBox;
          onChanged(box.localToGlobal(box.size.center(Offset.zero)));
        },
        child: Padding(
          padding: EdgeInsets.all((44 - size) / 2), // target sentuh 44
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: value ? k.primary : Colors.transparent,
              border: Border.all(color: k.primary, width: 2),
              borderRadius: BorderRadius.circular(min(k.checkRadius, size / 2)),
            ),
            child: AnimatedOpacity(
              opacity: value ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.check_rounded, size: size * .62, color: k.onStrong),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gambar progres khas tema: kelopak (Sakura), bar misi (Midnight), busur matahari (Matcha).
class ProgressSignature extends StatelessWidget {
  const ProgressSignature({super.key, required this.done, required this.total});
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final copy = BeresCopy.of(k.voice);
    const style = TextStyle(fontWeight: FontWeight.w600, fontSize: 14, height: 1.4);
    final full = copy.progress(done, total);
    final msg = Text(full, style: style);
    final all = total > 0 && done == total;
    if (k.id == BeresThemeId.tangguh) {
      // Angka sudah ditulis besar di kiri, jadi jangan diulang di kalimat (gaya bahasa bisa dari tema lain).
      final rest = Text(full.startsWith('$done ') ? full.substring('$done '.length) : full, style: style);
      return BeresCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (all)
              msg
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$done', style: k.display.copyWith(fontSize: 38, height: .9, color: k.ink)),
                  const SizedBox(width: 10),
                  Expanded(child: rest),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < total; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 10,
                      margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
                      decoration: BoxDecoration(color: all ? k.accent : (i < done ? k.primary : k.line), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    return BeresCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CustomPaint(
              size: k.id == BeresThemeId.mekar ? const Size(56, 56) : const Size(60, 38),
              painter: k.id == BeresThemeId.mekar
                  ? PetalPainter(done: done, total: total, on: k.primary, off: k.line, center: k.accent)
                  : SunArcPainter(progress: v, track: k.line, fill: k.primary, sun: k.accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: msg),
        ],
      ),
    );
  }
}

class PetalPainter extends CustomPainter {
  PetalPainter({required this.done, required this.total, required this.on, required this.off, required this.center});
  final int done, total;
  final Color on, off, center;

  @override
  void paint(Canvas c, Size s) {
    final n = max(total, 1), r = s.width / 2, cen = s.center(Offset.zero);
    for (var i = 0; i < n; i++) {
      c.save();
      c.translate(cen.dx, cen.dy);
      c.rotate(i * 2 * pi / n);
      c.drawOval(Rect.fromCenter(center: Offset(0, -r * .47), width: r * .5, height: r * .87), Paint()..color = i < done ? on : off);
      c.restore();
    }
    c.drawCircle(cen, r * .22, Paint()..color = center);
  }

  @override
  bool shouldRepaint(PetalPainter o) => o.done != done || o.total != total || o.on != on;
}

class SunArcPainter extends CustomPainter {
  SunArcPainter({required this.progress, required this.track, required this.fill, required this.sun});
  final double progress;
  final Color track, fill, sun;

  @override
  void paint(Canvas c, Size s) {
    final rad = s.width * .4, cen = Offset(s.width / 2, s.height * .84);
    final rect = Rect.fromCircle(center: cen, radius: rad);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawArc(rect, pi, pi, false, stroke..color = track);
    if (progress > 0) c.drawArc(rect, pi, pi * progress, false, stroke..color = fill);
    final a = pi * (1 - progress);
    c.drawCircle(Offset(cen.dx + rad * cos(a), cen.dy - rad * sin(a)), 5.5, Paint()..color = sun);
  }

  @override
  bool shouldRepaint(SunArcPainter o) => o.progress != progress || o.fill != fill;
}

/// Tanda kecil tiap tema di onboarding, digambar dengan warna tema itu sendiri.
class ThemeMark extends StatelessWidget {
  const ThemeMark(this.id, {super.key});
  final BeresThemeId id;

  @override
  Widget build(BuildContext context) {
    final t = BeresTokens.forId(id);
    return switch (id) {
      BeresThemeId.mekar => CustomPaint(
        size: const Size(32, 32),
        painter: PetalPainter(done: 3, total: 5, on: t.primary, off: t.line, center: t.accent),
      ),
      BeresThemeId.tangguh => Container(
        width: 40,
        height: 14,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(2)),
        child: Row(
          children: [
            for (final (i, c) in [t.primary, t.primary, t.accent, t.line].indexed)
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < 3 ? 1.75 : 0),
                  decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(1)),
                ),
              ),
          ],
        ),
      ),
      BeresThemeId.kalem => CustomPaint(
        size: const Size(40, 26),
        painter: SunArcPainter(progress: .6, track: t.line, fill: t.primary, sun: t.accent),
      ),
    };
  }
}

/// Pilihan tunggal bersegmen (Prioritas, Frekuensi).
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.values, required this.labels, required this.selected, required this.onChanged});
  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: k.surface,
        border: Border.all(color: k.line),
        borderRadius: BorderRadius.circular(k.controlRadius),
      ),
      // Penanda pilihan meluncur ke segmen baru (kurva Ritme HR), bukan lompat.
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: context.motion(Motion.slide),
              curve: Motion.spring,
              alignment: Alignment(values.length == 1 ? 0 : -1 + 2 * values.indexOf(selected) / (values.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / values.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: k.strong, borderRadius: BorderRadius.circular(k.pill ? 999 : 4)),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, v) in values.indexed)
                Expanded(
                  child: Semantics(
                    selected: v == selected,
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(k.pill ? 999 : 4),
                      onTap: () => onChanged(v),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: context.motion(Motion.fast),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: v == selected ? k.onStrong : k.muted,
                              fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                            ),
                            child: Text(labels[i]),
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
  }
}

/// Chip yang bisa dinyalakan/dimatikan.
class ToggleChip extends StatelessWidget {
  const ToggleChip({super.key, required this.label, required this.on, required this.onTap, this.square = false});
  final String label;
  final bool on, square;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Semantics(
      selected: on,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: square ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: square ? Alignment.center : null,
          decoration: BoxDecoration(
            color: on ? k.strong : k.surface,
            border: Border.all(color: on ? k.strong : k.line),
            borderRadius: BorderRadius.circular(square ? (k.id == BeresThemeId.mekar ? 999 : k.checkRadius) : k.controlRadius),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? k.onStrong : k.ink, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ),
    );
  }
}

/// Judul kecil bagian, dengan keterangan di kanan.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 13, color: k.muted)),
        ],
      ),
    );
  }
}

/// Titik warna list + nama list.
class ListDot extends StatelessWidget {
  const ListDot({super.key, required this.color, required this.name, this.style});
  final Color color;
  final String name;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(name, style: style),
    ],
  );
}

/// Membatasi lebar isi di layar lebar (web/tablet) supaya tetap proporsional seperti ponsel.
class CenteredBody extends StatelessWidget {
  const CenteredBody({super.key, required this.child, this.alignment = Alignment.topCenter, this.heightFactor});
  final Widget child;
  final AlignmentGeometry alignment;

  /// 1 = setinggi isinya (untuk bilah bawah); null = mengisi tinggi yang ada.
  final double? heightFactor;

  static const double maxWidth = 600;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    heightFactor: heightFactor,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Aksi utama layar penuh: tombol lebar di bawah, di jangkauan jempol.
/// Pasang sebagai `bottomNavigationBar`: snackbar muncul di atasnya, dan jarak keyboard di sini
/// membuat tombol ikut naik tepat di atas keyboard. Menggantikan tombol kecil di kanan atas.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: k.strong,
        foregroundColor: k.onStrong,
        disabledBackgroundColor: k.line,
        disabledForegroundColor: k.muted,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      child: Text(label),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: k.bg,
          border: Border(top: BorderSide(color: k.line)),
        ),
        child: SafeArea(
          top: false,
          // heightFactor 1: di slot bawah Scaffold, Align biasa memanjang setinggi layar.
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: CenteredBody.maxWidth),
              child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 12), child: button),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanya nama list (baru atau ganti nama). Null = batal.
Future<String?> askListName(BuildContext context, {String initial = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      void done() {
        final v = c.text.trim();
        Navigator.pop(ctx, v.isEmpty ? null : v);
      }

      return AlertDialog(
        title: Text(initial.isEmpty ? 'List baru' : 'Ganti nama list'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Misal: Pribadi, Kuliah, Bisnis', counterText: ''),
          onSubmitted: (_) => done(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: done, child: Text(initial.isEmpty ? 'Buat' : 'Simpan')),
        ],
      );
    },
  ).whenComplete(c.dispose);
}
