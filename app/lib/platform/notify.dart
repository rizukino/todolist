import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/care.dart';
import 'notify_stub.dart' if (dart.library.io) 'notify_io.dart' as platform;

/// Notifikasi bisa dipasang di perangkat ini (Android).
bool get notifySupported => platform.supported;

Future<bool> notifyGranted() => platform.granted();

/// Minta izin notifikasi (Android 13 ke atas); true kalau diberi.
Future<bool> requestNotify() => platform.request();

/// Memasang ulang semua notifikasi (pengingat tugas dan pengingat badan) setiap kali datanya berubah.
/// Izin diminta sekali, pada saat pertama ada pengingat yang perlu dipasang.
class NotifySync with WidgetsBindingObserver {
  NotifySync(this.store) {
    if (!platform.supported) return;
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_soon);
    _soon();
  }
  final BeresStore store;
  Timer? _debounce;
  String? _sent;

  void _soon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 1200), _push);
  }

  Future<void> _push() async {
    final now = DateTime.now();
    final alarms = [...careAlarms(store.care, now), ...taskAlarms(store.openTasks, now, listName: store.listNameOf)];
    final json = [for (final a in alarms) a.toJson()];
    final key = jsonEncode(json);
    if (key == _sent) return;
    if (alarms.isNotEmpty && !store.notifyAsked && !await platform.granted()) {
      store.markNotifyAsked();
      await platform.request();
    }
    _sent = key;
    await platform.schedule(json);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _soon();
  }
}
