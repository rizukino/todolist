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
  _handle(on);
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

void Function(String date, int steps)? _onDay;

/// Hitung langkah saat Beres tertutup (layanan dengan notifikasi kecil yang menetap). [seed] = langkah hari ini.
Future<bool> bgStart(int seed, void Function(String date, int steps) onDay) async {
  if (!Platform.isAndroid) return false;
  _onDay = onDay;
  _handle(null);
  try {
    return await _ch.invokeMethod<bool>('bgStart', {'seed': seed}) ?? false;
  } on Object {
    return false;
  }
}

Future<void> bgStop() async {
  _onDay = null;
  try {
    await _ch.invokeMethod<void>('bgStop');
  } on Object {
    // bukan Android
  }
}

/// Langkah per hari (yyyy-MM-dd) yang dicatat layanan, sampai 14 hari.
Future<Map<String, int>> bgHistory() async {
  if (!Platform.isAndroid) return const {};
  try {
    final m = await _ch.invokeMapMethod<String, int>('bgHistory');
    return m ?? const {};
  } on Object {
    return const {};
  }
}

void Function(double)? _onReading;

void _handle(void Function(double)? on) {
  if (on != null) _onReading = on;
  _ch.setMethodCallHandler((call) async {
    if (call.method == 'steps' && call.arguments is num) _onReading?.call((call.arguments as num).toDouble());
    if (call.method == 'day' && call.arguments is Map) {
      final m = call.arguments as Map;
      if (m['date'] is String && m['steps'] is int) _onDay?.call(m['date'] as String, m['steps'] as int);
    }
  });
}
