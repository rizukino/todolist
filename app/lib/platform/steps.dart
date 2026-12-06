import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import 'steps_stub.dart' if (dart.library.io) 'steps_io.dart' as platform;

/// Sensor langkah ada (Android dengan sensor penghitung langkah).
Future<bool> stepsAvailable() => platform.available();

/// Minta izin Aktivitas fisik; true kalau diberi.
Future<bool> requestSteps() => platform.request();

/// Total langkah dari sensor sejak HP dinyalakan, atau null.
Future<double?> readSteps() => platform.read();

/// Membaca sensor saat aplikasi dibuka dan setiap kembali ke depan, kalau user sudah menyalakan hitung langkah.
class StepSync with WidgetsBindingObserver {
  StepSync(this.store) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }
  final BeresStore store;

  Future<void> _init() async {
    store.setStepsAvailable(await stepsAvailable());
    if (store.stepsAvailable) await refresh();
  }

  Future<void> refresh() async {
    if (!store.stepsOn) return;
    final r = await readSteps();
    if (r != null) store.recordSteps(r);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }
}
