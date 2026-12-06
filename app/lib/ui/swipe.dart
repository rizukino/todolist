import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/beres_theme.dart';

/// Geser baris ke kanan untuk menandai beres (atau membatalkan kalau sudah beres), ke kiri untuk menghapus.
/// Lewat ambang, ponsel bergetar sekali; dilepas di situ, aksinya jalan.
/// Centang di baris tetap ada untuk ketuk biasa dan pembaca layar; hapus juga ada sebagai aksi pembaca layar.
class SwipeToDone extends StatefulWidget {
  const SwipeToDone({super.key, required this.done, required this.onCommit, required this.child, this.anchor = const Offset(22, 22), this.onDelete});
  final bool done;

  /// Geser ke kiri lewat ambang. Null = hanya bisa digeser ke kanan.
  final VoidCallback? onDelete;

  /// Dipanggil dengan posisi global [anchor] (titik tengah centang) supaya letupan muncul di sana.
  final void Function(Offset at) onCommit;
  final Widget child;
  final Offset anchor;

  @override
  State<SwipeToDone> createState() => _SwipeToDoneState();
}

class _SwipeToDoneState extends State<SwipeToDone> with SingleTickerProviderStateMixin {
  late final _dx = AnimationController.unbounded(vsync: this);
  double _width = 1;
  bool _armed = false;

  double get _threshold => min(140, _width * .38);

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails d) {
    _dx.value = (_dx.value + d.delta.dx).clamp(widget.onDelete == null ? 0 : -_width, _width);
    final armed = _dx.value.abs() >= _threshold;
    if (armed != _armed) {
      if (armed) HapticFeedback.selectionClick();
      setState(() => _armed = armed);
    }
  }

  Future<void> _end(DragEndDetails d) async {
    final dur = context.motion(const Duration(milliseconds: 220));
    if (_dx.value < 0) {
      final del = _armed || (d.primaryVelocity ?? 0) < -900 && _dx.value < -_threshold * .5;
      if (del) {
        HapticFeedback.mediumImpact();
        await _dx.animateTo(-_width, duration: dur, curve: Motion.emphasized);
        widget.onDelete!();
        // Barisnya hilang dari daftar; kalau masih ada (mis. gagal), kembalikan.
        if (mounted) _dx.value = 0;
        if (mounted) setState(() => _armed = false);
        return;
      }
      if (!mounted) return;
      setState(() => _armed = false);
      await _dx.animateTo(0, duration: context.motion(const Duration(milliseconds: 380)), curve: Motion.spring);
      return;
    }
    final go = _armed || (d.primaryVelocity ?? 0) > 900 && _dx.value > _threshold * .5;
    if (go) {
      HapticFeedback.mediumImpact();
      final box = context.findRenderObject() as RenderBox?;
      final at = box?.localToGlobal(widget.anchor) ?? Offset.zero;
      await _dx.animateTo(_width * .55, duration: dur, curve: Motion.emphasized);
      widget.onCommit(at);
    }
    if (!mounted) return;
    setState(() => _armed = false);
    await _dx.animateTo(0, duration: context.motion(const Duration(milliseconds: 380)), curve: Motion.spring);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final fill = widget.done ? k.line : k.strong;
    final fg = widget.done ? k.ink : k.onStrong;
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth.isFinite ? box.maxWidth : 360;
        return Semantics(
          customSemanticsActions: {if (widget.onDelete != null) const CustomSemanticsAction(label: 'Hapus'): widget.onDelete!},
          child: GestureDetector(
            onHorizontalDragUpdate: _update,
            onHorizontalDragEnd: _end,
            onHorizontalDragCancel: () => _dx.animateTo(0, duration: context.motion(Motion.fast), curve: Motion.emphasized),
            child: AnimatedBuilder(
              animation: _dx,
              child: widget.child,
              builder: (context, child) {
                final x = _dx.value;
                final p = (x.abs() / _threshold).clamp(0.0, 1.0);
                return Stack(
                  children: [
                    if (x < 0)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(k.tileRadius),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              width: -x,
                              alignment: Alignment.centerRight,
                              clipBehavior: Clip.hardEdge,
                              decoration: BoxDecoration(color: k.late),
                              child: UnconstrainedBox(
                                alignment: Alignment.centerRight,
                                constrainedAxis: Axis.vertical,
                                clipBehavior: Clip.hardEdge,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 14),
                                  child: Opacity(
                                    opacity: p,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (-x > 96) ...[
                                          Text(
                                            'Hapus',
                                            style: TextStyle(color: k.onStrong, fontWeight: FontWeight.w800, fontSize: 14),
                                            maxLines: 1,
                                            overflow: TextOverflow.clip,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        AnimatedScale(
                                          scale: _armed ? 1.25 : 1,
                                          duration: context.motion(Motion.fast),
                                          curve: Motion.spring,
                                          child: Icon(Icons.delete_outline_rounded, color: k.onStrong, size: 22),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (x > 0)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(k.tileRadius),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: x,
                              alignment: Alignment.centerLeft,
                              clipBehavior: Clip.hardEdge,
                              decoration: BoxDecoration(color: fill),
                              child: UnconstrainedBox(
                                alignment: Alignment.centerLeft,
                                constrainedAxis: Axis.vertical,
                                clipBehavior: Clip.hardEdge,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 14),
                                  child: Opacity(
                                    opacity: p,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedScale(
                                          scale: _armed ? 1.25 : 1,
                                          duration: context.motion(Motion.fast),
                                          curve: Motion.spring,
                                          child: Icon(widget.done ? Icons.undo_rounded : Icons.check_rounded, color: fg, size: 22),
                                        ),
                                        if (x > 96) ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            widget.done ? 'Batal beres' : 'Beres',
                                            style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 14),
                                            maxLines: 1,
                                            overflow: TextOverflow.clip,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Transform.translate(
                      offset: Offset(x, 0),
                      child: ColoredBox(color: k.bg, child: child),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
