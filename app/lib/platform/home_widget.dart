import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/recurrence.dart';
import '../domain/task.dart';
import '../theme/beres_theme.dart';
import '../ui/today.dart';
import 'home_widget_stub.dart' if (dart.library.io) 'home_widget_io.dart' as platform;

/// Isi widget layar utama Android.
class HomeWidgetContent {
  HomeWidgetContent(BeresStore s) : theme = s.theme, tasks = s.todayTasks, mood = s.moodOn(s.today), date = s.today.toIso8601String().substring(0, 10);
  final BeresThemeId theme;

  /// Tanggal isi ini (yyyy-mm-dd); widget menyembunyikan isi yang sudah lewat hari.
  final String date;
  final List<Task> tasks;
  final int? mood;

  int get done => tasks.where((t) => t.done).length;
  List<Task> get open => tasks.where((t) => !t.done).toList();
  double get ratio => tasks.isEmpty ? 0 : done / tasks.length;

  String get title => tasks.isEmpty
      ? 'Hari ini masih kosong'
      : open.isEmpty
      ? 'Semua beres hari ini'
      : '$done dari ${tasks.length} beres, ${open.length} lagi';

  List<String> get lines => [for (final t in open.take(3)) t.dueMinutes == null ? t.title : '${formatJam(t.dueMinutes!)}  ${t.title}'];

  String get signature => [date, theme.name, mood, done, ratio, ...lines, title].join('|');
}

/// Gambar pemandangan untuk widget: [size] logis, sudut atas membulat seperti kartunya.
Future<ui.Image> renderWidgetScene(HomeWidgetContent c, {Size size = const Size(320, 120), double scale = 3}) async {
  final k = BeresTokens.forId(c.theme);
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec)..scale(scale);
  final r = k.radius.toDouble();
  canvas.clipRRect(RRect.fromRectAndCorners(Offset.zero & size, topLeft: Radius.circular(r), topRight: Radius.circular(r)));
  LandscapePainter(k, progress: c.ratio, mood: c.mood, grown: min(c.done, LandscapePainter.maxGrown).toDouble()).paint(canvas, size);
  return rec.endRecording().toImage((size.width * scale).round(), (size.height * scale).round());
}

/// Mengirim isi terbaru ke widget setiap data berubah (ditunda sebentar supaya tidak beruntun).
class HomeWidgetSync with WidgetsBindingObserver {
  HomeWidgetSync(this.store) {
    if (!platform.supported) return;
    store.addListener(_schedule);
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  /// Kembali ke aplikasi (mis. keesokan harinya): kirim isi hari ini.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _schedule();
  }

  final BeresStore store;
  Timer? _t;
  String? _last;

  void _schedule() {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 800), _push);
  }

  Future<void> _push() async {
    if (!store.loaded) return;
    final c = HomeWidgetContent(store);
    if (c.signature == _last) return;
    _last = c.signature;
    final k = BeresTokens.forId(c.theme);
    try {
      final img = await renderWidgetScene(c);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      await platform.update(
        date: c.date,
        theme: c.theme.name,
        title: c.title,
        lines: c.lines,
        ink: k.ink.toARGB32(),
        muted: k.muted.toARGB32(),
        png: png?.buffer.asUint8List(),
      );
    } catch (e) {
      debugPrint('Beres: widget gagal diperbarui: $e');
    }
  }

  void dispose() {
    _t?.cancel();
    store.removeListener(_schedule);
    WidgetsBinding.instance.removeObserver(this);
  }
}
