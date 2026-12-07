import 'tilt_stub.dart' if (dart.library.io) 'tilt_io.dart' if (dart.library.js_interop) 'tilt_web.dart' as platform;

/// Dengarkan kemiringan HP (radian, positif = miring ke kanan) selama layar wadah air terbuka.
Future<bool> startTilt(void Function(double radians) on) => platform.start(on);

Future<void> stopTilt() => platform.stop();
