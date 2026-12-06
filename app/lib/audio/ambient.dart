import 'dart:async';

import 'ambient_stub.dart' if (dart.library.js_interop) 'ambient_web.dart' if (dart.library.io) 'ambient_io.dart' as platform;

/// Pemutar satu suara latar yang berulang. Implementasinya per platform:
/// Android memakai MediaPlayer lewat kanal `beres/ambient` (file OGG), web memakai Web Audio (file MP3).
abstract class AmbientBackend {
  /// Siapkan suara [key] (mis. 'hujan'), lalu mulai memutar berulang dengan volume [volume].
  Future<void> play(String key, double volume);

  /// Ubah volume (0..1) saat sedang memutar.
  Future<void> setVolume(double volume);

  /// Hentikan dan lepaskan suara.
  Future<void> stop();
}

/// Tanpa suara: dipakai di tes dan di platform yang belum didukung.
class SilentBackend implements AmbientBackend {
  @override
  Future<void> play(String key, double volume) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> stop() async {}
}

AmbientBackend platformAmbientBackend() => platform.createBackend();

/// Mengatur suara latar Fokus: masuk dan keluar dengan memudar, contoh singkat saat memilih suara.
class Ambient {
  Ambient([AmbientBackend? backend]) : _b = backend ?? SilentBackend();
  final AmbientBackend _b;

  /// Pembuat bawaan; main.dart menggantinya dengan pemutar platform.
  static AmbientBackend Function() backendFactory = SilentBackend.new;

  String? _playing;
  double _level = 0, _target = 0;
  Timer? _ramp, _previewEnd;
  int _gen = 0;

  String? get playing => _playing;

  /// Putar [key] berulang dan naikkan volumenya pelan ke [volume].
  void play(String key, double volume) {
    _previewEnd?.cancel();
    if (_playing == key) {
      _fadeTo(volume, const Duration(milliseconds: 600));
      return;
    }
    _ramp?.cancel();
    final gen = ++_gen;
    _playing = key;
    _level = 0;
    _b.play(key, 0).then((_) {
      if (gen == _gen) _fadeTo(volume, const Duration(milliseconds: 1400));
    }, onError: (_) {});
  }

  /// Contoh: putar [key] beberapa detik lalu memudar.
  void preview(String key, double volume) {
    play(key, volume);
    _previewEnd = Timer(const Duration(seconds: 4), stop);
  }

  void setVolume(double volume) {
    if (_playing == null) return;
    _fadeTo(volume, const Duration(milliseconds: 150));
  }

  /// Pudarkan lalu hentikan.
  void stop() {
    _previewEnd?.cancel();
    if (_playing == null) return;
    final gen = ++_gen;
    _fadeTo(
      0,
      const Duration(milliseconds: 700),
      then: () {
        if (gen != _gen) return;
        _playing = null;
        _b.stop();
      },
    );
  }

  void _fadeTo(double target, Duration d, {void Function()? then}) {
    _ramp?.cancel();
    _target = target.clamp(0, 1);
    final from = _level;
    const step = Duration(milliseconds: 50);
    final steps = (d.inMilliseconds / step.inMilliseconds).ceil().clamp(1, 1000);
    var i = 0;
    _ramp = Timer.periodic(step, (tm) {
      i++;
      // kurva kuadrat terasa lebih rata di telinga daripada garis lurus
      final p = i / steps;
      _level = from + (_target - from) * p;
      _b.setVolume(_level * _level);
      if (i >= steps) {
        tm.cancel();
        then?.call();
      }
    });
  }

  void dispose() {
    _ramp?.cancel();
    _previewEnd?.cancel();
    _gen++;
    _b.stop();
  }
}
