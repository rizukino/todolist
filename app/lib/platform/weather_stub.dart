bool get locationSupported => false;
Future<String?> fetchText(Uri u) async => null;
Future<bool> locationGranted() async => false;
Future<bool> requestLocation() async => false;
Future<({double lat, double lon, String? place})?> deviceLocation() async => null;
