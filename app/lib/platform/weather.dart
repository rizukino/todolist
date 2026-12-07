import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/weather.dart';
import 'weather_stub.dart' if (dart.library.io) 'weather_io.dart' if (dart.library.js_interop) 'weather_web.dart' as platform;

/// Lokasi perkiraan dari HP bisa dipakai di perangkat ini (Android).
bool get weatherLocationSupported => platform.locationSupported;

Future<bool> requestWeatherLocation() => platform.requestLocation();

/// Cari kota untuk cuaca (Open-Meteo, tanpa akun).
Future<List<City>> searchCities(String name) async {
  if (name.trim().length < 2) return const [];
  final t = await platform.fetchText(citySearchUri(name));
  if (t == null) return const [];
  try {
    return parseCities(jsonDecode(t) as Map<String, dynamic>);
  } on Object {
    return const [];
  }
}

/// Mengambil cuaca saat aplikasi dibuka, saat kembali ke depan, dan tiap 30 menit selama terbuka.
/// Izin lokasi tidak pernah diminta dari sini; hanya dari tombol "Pakai lokasi HP".
class WeatherSync with WidgetsBindingObserver {
  WeatherSync(this.store) {
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStore);
    _key = _sourceKey;
    refresh();
    Timer.periodic(const Duration(minutes: 30), (_) => refresh());
  }
  final BeresStore store;
  String? _key;
  DateTime? _last;
  bool _busy = false;

  String get _sourceKey => '${store.weatherSource}|${store.weatherCity?.lat}|${store.weatherCity?.lon}';

  void _onStore() {
    final k = _sourceKey;
    if (k == _key) return;
    _key = k;
    refresh(force: true);
  }

  Future<void> refresh({bool force = false}) async {
    final src = store.weatherSource;
    if (_busy || src == null) return;
    final now = DateTime.now();
    if (!force && _last != null && now.difference(_last!) < const Duration(minutes: 20)) return;
    _busy = true;
    try {
      double lat, lon;
      String place;
      if (src == 'city') {
        final c = store.weatherCity;
        if (c == null) return;
        (lat, lon, place) = (c.lat, c.lon, c.name);
      } else {
        if (!await platform.locationGranted()) return;
        final loc = await platform.deviceLocation();
        if (loc == null) return;
        (lat, lon, place) = (loc.lat, loc.lon, loc.place ?? store.weather?.place ?? '');
      }
      final t = await platform.fetchText(forecastUri(lat, lon));
      if (t == null) return;
      final w = parseForecast(jsonDecode(t) as Map<String, dynamic>, place: place, at: DateTime.now());
      if (w == null || store.weatherSource != src) return;
      _last = now;
      store.setWeather(w);
    } on Object {
      // jaringan putus atau data aneh: coba lagi nanti, pemandangan memakai data terakhir / mood
    } finally {
      _busy = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }
}
