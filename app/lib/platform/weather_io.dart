import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

const _ch = MethodChannel('beres/location');

bool get locationSupported => Platform.isAndroid;

Future<String?> fetchText(Uri u) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final rq = await c.getUrl(u);
    final rs = await rq.close().timeout(const Duration(seconds: 12));
    if (rs.statusCode != 200) return null;
    return await rs.transform(utf8.decoder).join();
  } on Object {
    return null;
  } finally {
    c.close();
  }
}

Future<bool> locationGranted() async {
  if (!locationSupported) return false;
  try {
    return await _ch.invokeMethod<bool>('granted') ?? false;
  } on Object {
    return false;
  }
}

Future<bool> requestLocation() async {
  if (!locationSupported) return false;
  try {
    return await _ch.invokeMethod<bool>('request') ?? false;
  } on Object {
    return false;
  }
}

Future<({double lat, double lon, String? place})?> deviceLocation() async {
  if (!locationSupported) return null;
  try {
    final m = await _ch.invokeMapMethod<String, Object?>('current');
    if (m == null || m['lat'] is! num || m['lon'] is! num) return null;
    return (lat: (m['lat'] as num).toDouble(), lon: (m['lon'] as num).toDouble(), place: m['place'] as String?);
  } on Object {
    return null;
  }
}
