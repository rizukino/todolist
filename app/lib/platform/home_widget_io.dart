import 'dart:io';

import 'package:flutter/services.dart';

final supported = Platform.isAndroid;

const _ch = MethodChannel('beres/widget');

Future<void> update({
  required String date,
  required String theme,
  required String title,
  required List<String> lines,
  required int ink,
  required int muted,
  Uint8List? png,
}) => _ch.invokeMethod('update', {'date': date, 'theme': theme, 'title': title, 'lines': lines, 'ink': ink, 'muted': muted, 'png': png});
