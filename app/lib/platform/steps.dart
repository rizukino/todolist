import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import 'steps_stub.dart' if (dart.library.io) 'steps_io.dart' as platform;

/// Sensor langkah ada (Android dengan sensor penghitung langkah).
Future<bool> stepsAvailable() => platform.available();

/// Minta izin Aktivitas fisik; true kalau diberi.
Future<bool> requestSteps() => platform.request();

/// Total langkah dari sensor sejak HP dinyalakan, atau null.
Future<double?> readSteps() => platform.read();

/// Selama aplikasi terbuka dan hitung langkah menyala, sensor didengarkan terus sehingga angkanya naik saat berjalan.
/// Saat aplikasi ditutup ke belakang, pendengarnya dilepas (hemat baterai).
class StepSync with WidgetsBindingObserver {
  StepSync(this.store) {
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStore);
    _init();
  }
  final BeresStore store;
  bool _live = false;
  bool _foreground = true;
  double? _pending;
  Timer? _flush;

  Future<void> _init() async {
    store.setStepsAvailable(await stepsAvailable());
    await _sync();
  }

  /// Dinyalakan dari kartu Badan: mulai mendengarkan tanpa menunggu aplikasi dibuka ulang.
  void _onStore() {
    if (store.stepsOn && !_live && _foreground) _sync();
  }

  Future<void> _sync() async {
    if (!store.stepsAvailable || !store.stepsOn || !_foreground) return;
    if (_live) return;
    _live = true;
    final ok = await platform.start(_onReading);
    if (!ok) {
      _live = false;
      final r = await readSteps();
      if (r != null) store.recordSteps(r);
    }
  }

  // Simpan paling sering tiap 3 detik; sensor bisa mengirim banyak pembacaan saat berjalan.
  void _onReading(double r) {
    _pending = r;
    _flush ??= Timer(const Duration(seconds: 3), _write);
  }

  void _write() {
    _flush?.cancel();
    _flush = null;
    final r = _pending;
    _pending = null;
    if (r != null) store.recordSteps(r);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      _sync();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _foreground = false;
      _write();
      if (_live) {
        _live = false;
        platform.stop();
      }
    }
  }
}
