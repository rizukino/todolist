import 'dart:io';

import 'package:flutter/services.dart';

const _ch = MethodChannel('beres/tilt');

Future<bool> start(void Function(double radians) on) async {
  if (!Platform.isAndroid) return false;
  _ch.setMethodCallHandler((call) async {
    if (call.method == 'tilt' && call.arguments is num) on((call.arguments as num).toDouble());
  });
  try {
    return await _ch.invokeMethod<bool>('start') ?? false;
  } on Object {
    return false;
  }
}

Future<void> stop() async {
  try {
    await _ch.invokeMethod<void>('stop');
  } on Object {
    // bukan Android
  }
}
