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

/// Hitung langkah di Android:
/// - "saat tertutup" menyala (bawaan): layanan latar dengan notifikasi kecil menghitung terus; aplikasi mengambil
///   hasil per hari setiap dibuka dan menerima angka baru selama terbuka.
/// - dimatikan: sensor hanya didengarkan selama Beres terbuka.
class StepSync with WidgetsBindingObserver {
  StepSync(this.store) {
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStore);
    _init();
  }
  final BeresStore store;
  bool _live = false, _bg = false, _foreground = true, _busy = false, _again = false;
  (bool, bool)? _seen;
  double? _pending;
  Timer? _flush;

  Future<void> _init() async {
    store.setStepsAvailable(await stepsAvailable());
    await _sync();
  }

  /// Hitung langkah dinyalakan/dimatikan atau pilihan "saat tertutup" diganti: sesuaikan tanpa menunggu.
  void _onStore() {
    final now = (store.stepsOn, store.stepsBackground);
    if (now == _seen) return;
    _seen = now;
    _sync();
  }

  Future<void> _sync() async {
    if (!store.stepsAvailable) return;
    if (_busy) {
      _again = true; // ada perubahan saat sedang menyesuaikan: ulangi setelah selesai
      return;
    }
    _busy = true;
    try {
      _seen = (store.stepsOn, store.stepsBackground);
      final wantBg = store.stepsOn && store.stepsBackground;
      if (!wantBg && _bg) {
        await platform.bgStop();
        _bg = false;
      }
      if (wantBg) {
        store.applyStepDays(await platform.bgHistory());
        if (!_bg) {
          await _stopLive();
          _bg = await platform.bgStart(store.body[store.today]?.steps ?? 0, (d, n) => store.applyStepDays({d: n}));
        }
        if (_bg) return;
      }
      if (store.stepsOn && _foreground && !_live) {
        _live = true;
        if (!await platform.start(_onReading)) {
          _live = false;
          final r = await readSteps();
          if (r != null) store.recordSteps(r);
        }
      }
    } finally {
      _busy = false;
      if (_again) {
        _again = false;
        _sync();
      }
    }
  }

  Future<void> _stopLive() async {
    _write();
    if (!_live) return;
    _live = false;
    await platform.stop();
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
      _stopLive();
    }
  }
}
