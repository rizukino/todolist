import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/weather.dart';

void main() {
  final now = DateTime(2026, 12, 7, 20, 10);

  test('kode cuaca Open-Meteo jadi langit Beres', () {
    expect([0, 2, 45, 53, 63, 82, 95].map(skyFromCode), [Sky.cerah, Sky.berawan, Sky.kabut, Sky.gerimis, Sky.hujan, Sky.hujan, Sky.badai]);
  });

  test('jawaban cuaca dibaca, barisnya pendek', () {
    final w = parseForecast(jsonDecode('{"current":{"temperature_2m":23.6,"weather_code":63,"is_day":0}}') as Map<String, dynamic>, place: 'Bandung', at: now)!;
    expect(w.line, 'Hujan di Bandung, 24°');
    expect(w.isDay, isFalse);
    final sky = SceneSky.fromWeather(w, now);
    expect((sky.level, sky.night, sky.dry), (1, true, false), reason: 'Desember musim hujan');
    expect(SceneSky.fromWeather(w, DateTime(2026, 8, 1)).dry, isTrue, reason: 'Agustus kemarau');
    expect(parseForecast(const {'current': {}}, place: '', at: now), isNull);
  });

  test('pencarian kota: Indonesia didahulukan', () {
    final c = parseCities(
      jsonDecode(
        '{"results":[{"name":"Bandung","latitude":1,"longitude":2,"country":"Malaysia","country_code":"MY"},'
        '{"name":"Bandung","latitude":-6.9,"longitude":107.6,"admin1":"Jawa Barat","country":"Indonesia","country_code":"ID"}]}',
      ) as Map<String, dynamic>,
    );
    expect(c.first.region, 'Jawa Barat, Indonesia');
    expect(parseCities(const {}), isEmpty);
  });

  test('store: cuaca tersimpan, kedaluwarsa setelah 3 jam, dan bisa dimatikan', () {
    var clock = now;
    final saved = <String, String>{};
    final s = BeresStore(InMemoryRepository(), clock: () => clock, persist: (k, v) => saved[k] = v);
    expect(s.sceneSky, isNull);
    s.setWeatherSource('city', city: (name: 'Bandung', region: 'Jawa Barat', lat: -6.9, lon: 107.6));
    s.setWeather(WeatherNow(sky: Sky.badai, temp: 22, isDay: false, place: 'Bandung', at: now));
    expect(s.sceneSky?.storm, isTrue);
    final r = BeresStore(InMemoryRepository(), clock: () => clock)..loadWeather(saved['weather_v1']);
    expect(r.weatherCity?.name, 'Bandung');
    expect(r.weather?.line, 'Badai petir di Bandung, 22°');
    clock = now.add(const Duration(hours: 4));
    expect(r.sceneSky, isNull, reason: 'data lama: langit kembali ikut mood');
    s.setWeatherSource(null);
    expect(s.weather, isNull);
  });
}
