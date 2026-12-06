import 'dart:io';

import 'package:flutter/services.dart';

import 'ambient.dart';

AmbientBackend createBackend() => Platform.isAndroid ? _AndroidBackend() : SilentBackend();

/// Android: MediaPlayer di MainActivity.kt. File OGG dipakai karena MediaPlayer mengulangnya tanpa jeda.
class _AndroidBackend implements AmbientBackend {
  static const _ch = MethodChannel('beres/ambient');

  @override
  Future<void> play(String key, double volume) => _ch.invokeMethod('play', {'asset': 'assets/sounds/$key.ogg', 'volume': volume});

  @override
  Future<void> setVolume(double volume) => _ch.invokeMethod('setVolume', {'volume': volume});

  @override
  Future<void> stop() => _ch.invokeMethod('stop');
}
