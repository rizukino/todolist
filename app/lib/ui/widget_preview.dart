import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../platform/home_widget.dart';
import '../theme/beres_theme.dart';
import 'today.dart';

/// Pratinjau widget layar utama Android di Saya, dengan cara memasangnya.
class HomeWidgetPreview extends StatelessWidget {
  const HomeWidgetPreview({super.key, required this.store});
  final BeresStore store;

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final c = HomeWidgetContent(store);
    final r = BorderRadius.circular(k.radius);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Semantics(
            label: 'Pratinjau widget: ${c.title}${c.lines.isEmpty ? '' : '. ${c.lines.join(', ')}'}',
            excludeSemantics: true,
            child: Container(
              width: 280,
              decoration: BoxDecoration(
                color: k.surface,
                borderRadius: r,
                border: Border.all(color: k.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 96,
                    child: CustomPaint(
                      painter: LandscapePainter(k, progress: c.ratio, mood: c.mood, grown: min(c.done, LandscapePainter.maxGrown).toDouble()),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: k.ink),
                        ),
                        const SizedBox(height: 4),
                        for (final l in c.lines)
                          Text(
                            l,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: k.muted, height: 1.35),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Di Android: tekan lama layar utama, pilih Widget, lalu cari Beres. Isinya ikut berubah setiap ada tugas yang beres.',
          style: TextStyle(color: k.muted, fontSize: 12.5, height: 1.4),
        ),
      ],
    );
  }
}
