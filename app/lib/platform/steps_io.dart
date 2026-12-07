import 'dart:io';

import 'package:flutter/services.dart';

const _ch = MethodChannel('beres/steps');

Future<bool> available() async {
  if (!Platform.isAndroid) return false;
  try {
    return await _ch.invokeMethod<bool>('available') ?? false;
  } on Object {
    return false;
  }
}

Future<bool> request() async {
  try {
    return await _ch.invokeMethod<bool>('request') ?? false;
  } on Object {
    return false;
  }
}

Future<double?> read() async {
  try {
    return await _ch.invokeMethod<double>('read');
  } on Object {
    return null;
  }
}

/// Dengarkan sensor terus selama aplikasi terbuka; [on] menerima setiap pembacaan baru.
Future<bool> start(void Function(double reading) on) async {
  if (!Platform.isAndroid) return false;
  _ch.setMethodCallHandler((call) async {
    if (call.method == 'steps' && call.arguments is num) on((call.arguments as num).toDouble());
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
    // tidak ada sensor / bukan Android
  }
}
