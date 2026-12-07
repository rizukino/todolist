Future<bool> available() async => false;
Future<bool> request() async => false;
Future<double?> read() async => null;
Future<bool> start(void Function(double reading) on) async => false;
Future<void> stop() async {}
