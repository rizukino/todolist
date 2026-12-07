import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

const _ch = MethodChannel('beres/notify');

bool get supported => Platform.isAndroid;

Future<bool> granted() async {
  if (!supported) return false;
  try {
    return await _ch.invokeMethod<bool>('granted') ?? false;
  } on Object {
    return false;
  }
}

Future<bool> request() async {
  if (!supported) return false;
  try {
    return await _ch.invokeMethod<bool>('request') ?? false;
  } on Object {
    return false;
  }
}

Future<void> schedule(List<Map<String, dynamic>> items) async {
  if (!supported) return;
  try {
    await _ch.invokeMethod<void>('schedule', {'items': jsonEncode(items)});
  } on Object {
    // gagal memasang: dicoba lagi saat data berubah
  }
}
