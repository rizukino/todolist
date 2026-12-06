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
