/// Cuaca asli untuk pemandangan Hari ini. Data dari Open-Meteo (tanpa akun); dihitung di HP.
enum Sky {
  cerah('Cerah'),
  berawan('Berawan'),
  kabut('Berkabut'),
  gerimis('Gerimis'),
  hujan('Hujan'),
  badai('Badai petir');

  const Sky(this.label);
  final String label;
}

/// Kode cuaca WMO (Open-Meteo) ke langit Beres.
Sky skyFromCode(int code) => switch (code) {
  0 || 1 => Sky.cerah,
  2 || 3 => Sky.berawan,
  45 || 48 => Sky.kabut,
  51 || 53 || 55 || 56 || 57 || 61 || 80 => Sky.gerimis,
  63 || 65 || 66 || 67 || 81 || 82 || 71 || 73 || 75 || 77 || 85 || 86 => Sky.hujan,
  95 || 96 || 99 => Sky.badai,
  _ => Sky.berawan,
};

/// Musim di Indonesia: hujan November sampai Maret, kemarau April sampai Oktober.
bool isRainySeason(DateTime d) => d.month >= 11 || d.month <= 3;

class WeatherNow {
  const WeatherNow({required this.sky, required this.temp, required this.isDay, required this.place, required this.at});
  final Sky sky;
  final int temp;
  final bool isDay;
  final String place;
  final DateTime at;

  /// Masih dipakai untuk pemandangan sampai 3 jam; setelah itu langit kembali ikut mood.
  bool freshAt(DateTime now) => now.difference(at).inMinutes.abs() < 180;

  /// "Hujan di Bandung, 24°". Malam yang cerah disebut cerah juga.
  String get line => place.isEmpty ? '${sky.label}, $temp°' : '${sky.label} di $place, $temp°';

  Map<String, dynamic> toJson() => {'sky': sky.name, 'temp': temp, 'day': isDay, 'place': place, 'at': at.toIso8601String()};
  static WeatherNow? fromJson(Map<String, dynamic> j) {
    final sky = Sky.values.asNameMap()[j['sky']];
    final at = DateTime.tryParse(j['at'] as String? ?? '');
    if (sky == null || at == null) return null;
    return WeatherNow(sky: sky, temp: (j['temp'] as num?)?.round() ?? 0, isDay: j['day'] != false, place: j['place'] as String? ?? '', at: at);
  }
}

/// Jawaban Open-Meteo `current=temperature_2m,weather_code,is_day`.
WeatherNow? parseForecast(Map<String, dynamic> j, {required String place, required DateTime at}) {
  final cur = j['current'];
  if (cur is! Map) return null;
  final code = cur['weather_code'], temp = cur['temperature_2m'];
  if (code is! num || temp is! num) return null;
  return WeatherNow(sky: skyFromCode(code.toInt()), temp: temp.round(), isDay: cur['is_day'] != 0, place: place, at: at);
}

Uri forecastUri(double lat, double lon) => Uri.https('api.open-meteo.com', '/v1/forecast', {
  'latitude': lat.toStringAsFixed(3),
  'longitude': lon.toStringAsFixed(3),
  'current': 'temperature_2m,weather_code,is_day',
  'timezone': 'auto',
});

Uri citySearchUri(String name) =>
    Uri.https('geocoding-api.open-meteo.com', '/v1/search', {'name': name.trim(), 'count': '6', 'language': 'id', 'format': 'json'});

typedef City = ({String name, String region, double lat, double lon});

/// Hasil pencarian kota; kota di Indonesia didahulukan.
List<City> parseCities(Map<String, dynamic> j) {
  final r = j['results'];
  if (r is! List) return const [];
  final out = <(bool, City)>[];
  for (final x in r) {
    if (x is! Map || x['name'] is! String || x['latitude'] is! num || x['longitude'] is! num) continue;
    final region = [x['admin1'], x['country']].whereType<String>().where((s) => s.isNotEmpty).join(', ');
    out.add((
      x['country_code'] == 'ID',
      (name: x['name'] as String, region: region, lat: (x['latitude'] as num).toDouble(), lon: (x['longitude'] as num).toDouble()),
    ));
  }
  out.sort((a, b) => (b.$1 ? 1 : 0) - (a.$1 ? 1 : 0));
  return [for (final c in out) c.$2];
}

/// Yang digambar di pemandangan: tingkat cuaca seperti mood (1 hujan .. 5 bersinar), malam, badai, kabut, musim.
class SceneSky {
  const SceneSky({this.level, this.night = false, this.storm = false, this.fog = false, this.dry = false});
  final int? level;
  final bool night, storm, fog, dry;

  /// Dari cuaca asli; [now] menentukan musim.
  factory SceneSky.fromWeather(WeatherNow w, DateTime now) => SceneSky(
    level: switch (w.sky) {
      Sky.cerah => 4,
      Sky.berawan || Sky.kabut => 3,
      Sky.gerimis => 2,
      Sky.hujan || Sky.badai => 1,
    },
    night: !w.isDay,
    storm: w.sky == Sky.badai,
    fog: w.sky == Sky.kabut,
    dry: !isRainySeason(now),
  );

  @override
  bool operator ==(Object other) =>
      other is SceneSky && other.level == level && other.night == night && other.storm == storm && other.fog == fog && other.dry == dry;

  @override
  int get hashCode => Object.hash(level, night, storm, fog, dry);
}
