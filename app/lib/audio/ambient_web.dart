import 'dart:js_interop';

import 'package:flutter/services.dart';

import 'ambient.dart';

AmbientBackend createBackend() => _WebBackend();

/// Web: Web Audio API. Buffer yang sudah didekode diulang oleh AudioBufferSourceNode, jadi tanpa jeda.
class _WebBackend implements AmbientBackend {
  _Ctx? _ctx;
  _Gain? _gain;
  _Src? _src;
  final _buffers = <String, _Buf>{};

  /// Panjang tepat setiap loop (lihat tool/gen_ambient.py).
  static const _loopSeconds = 48.0;

  _Ctx _context() {
    final c = _ctx ??= _Ctx();
    // Dipanggil langsung dari ketukan user, supaya browser mengizinkan suara.
    c.resume();
    return c;
  }

  @override
  Future<void> play(String key, double volume) async {
    final ctx = _context();
    _stopSource();
    var buf = _buffers[key];
    if (buf == null) {
      final data = await rootBundle.load('assets/sounds/$key.mp3');
      final bytes = Uint8List.fromList(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      buf = await ctx.decodeAudioData(bytes.buffer.toJS).toDart;
      _buffers[key] = buf;
    }
    final gain = _gain ??= (ctx.createGain()..connect(ctx.destination));
    gain.gain.value = volume;
    final src = ctx.createBufferSource()
      ..buffer = buf
      ..loop = true;
    // MP3 bisa membawa sedikit hening di awal dari encoder; lompati supaya sambungannya rapat.
    final extra = buf.duration - _loopSeconds;
    if (extra > 0) {
      final lead = extra < 0.03 ? extra : 0.025;
      src
        ..loopStart = lead
        ..loopEnd = lead + _loopSeconds;
    }
    src.connect(gain);
    src.start(0, extra > 0 ? (extra < 0.03 ? extra : 0.025) : 0);
    _src = src;
  }

  @override
  Future<void> setVolume(double volume) async {
    final g = _gain, ctx = _ctx;
    if (g == null || ctx == null) return;
    g.gain.setTargetAtTime(volume, ctx.currentTime, 0.02);
  }

  @override
  Future<void> stop() async => _stopSource();

  void _stopSource() {
    final s = _src;
    _src = null;
    if (s == null) return;
    try {
      s.stop();
      s.disconnect();
    } catch (_) {}
  }
}

@JS('AudioContext')
extension type _Ctx._(JSObject _) implements JSObject {
  external factory _Ctx();
  external JSPromise<_Buf> decodeAudioData(JSArrayBuffer data);
  external _Src createBufferSource();
  external _Gain createGain();
  external JSObject get destination;
  external double get currentTime;
  external JSPromise<JSAny?> resume();
}

extension type _Buf._(JSObject _) implements JSObject {
  external double get duration;
}

extension type _Param._(JSObject _) implements JSObject {
  external set value(double v);
  external void setTargetAtTime(double target, double startTime, double timeConstant);
}

extension type _Node._(JSObject _) implements JSObject {
  external void connect(JSObject destination);
  external void disconnect();
}

extension type _Src._(JSObject _) implements _Node {
  external set buffer(_Buf b);
  external set loop(bool v);
  external set loopStart(double v);
  external set loopEnd(double v);
  external void start([double when, double offset]);
  external void stop();
}

extension type _Gain._(JSObject _) implements _Node {
  external _Param get gain;
}
