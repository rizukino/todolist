Future<bool> available() async => false;
Future<bool> request() async => false;
Future<double?> read() async => null;
Future<bool> start(void Function(double reading) on) async => false;
Future<void> stop() async {}
Future<bool> bgStart(int seed, void Function(String date, int steps) onDay) async => false;
Future<void> bgStop() async {}
Future<Map<String, int>> bgHistory() async => const {};
