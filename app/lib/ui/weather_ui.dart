import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/weather.dart';
import '../platform/weather.dart';
import '../theme/beres_theme.dart';

/// "Lokasi HP" / "Bandung" / "Belum diatur" untuk baris Cuaca di Saya.
String weatherSourceLabel(BeresStore store) => switch (store.weatherSource) {
  'auto' => 'Lokasi HP',
  'city' => store.weatherCity?.name ?? 'Kota pilihan',
  _ => 'Mati',
};

/// Atur cuaca di pemandangan: lokasi perkiraan HP (Android) atau kota yang diketik, atau matikan.
Future<void> showWeatherSetup(BuildContext context, BeresStore store) {
  final k = BeresTokens.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: k.surface,
    builder: (_) => _WeatherSheet(store: store),
  );
}

class _WeatherSheet extends StatefulWidget {
  const _WeatherSheet({required this.store});
  final BeresStore store;

  @override
  State<_WeatherSheet> createState() => _WeatherSheetState();
}

class _WeatherSheetState extends State<_WeatherSheet> {
  final _q = TextEditingController();
  Timer? _wait;
  List<City> _found = const [];
  bool _searching = false, _denied = false, _noResult = false;

  @override
  void dispose() {
    _wait?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onType(String v) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 450), () async {
      if (v.trim().length < 2) {
        setState(() {
          _found = const [];
          _noResult = false;
        });
        return;
      }
      setState(() => _searching = true);
      final r = await searchCities(v);
      if (!mounted || _q.text != v) return;
      setState(() {
        _found = r;
        _searching = false;
        _noResult = r.isEmpty;
      });
    });
  }

  Future<void> _useDevice() async {
    if (!await requestWeatherLocation()) {
      setState(() => _denied = true);
      return;
    }
    widget.store.setWeatherSource('auto');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final k = BeresTokens.of(context);
    final store = widget.store;
    final muted = TextStyle(color: k.muted, fontSize: 13, height: 1.35);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cuaca di pemandangan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          const SizedBox(height: 4),
          Text('Langit di Hari ini ikut cuaca di tempatmu: hujan, cerah, malam, dan musimnya.', style: muted),
          const SizedBox(height: 14),
          if (weatherLocationSupported) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _useDevice,
                icon: const Icon(Icons.near_me_rounded, size: 18),
                label: const Text('Pakai lokasi HP'),
                style: FilledButton.styleFrom(
                  backgroundColor: k.strong,
                  foregroundColor: k.onStrong,
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(k.controlRadius)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(_denied ? 'Izin lokasi tidak diberi. Ketik nama kotamu di bawah.' : 'Lokasi kira-kira setingkat kota, bukan titik persis.', style: muted),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _q,
            onChanged: _onType,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: weatherLocationSupported ? 'Atau ketik nama kota' : 'Ketik nama kota',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : null,
            ),
          ),
          if (_noResult)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Kota itu belum ketemu. Coba ejaan lain, atau periksa internet.', style: muted),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final c in _found)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.location_city_rounded, color: k.muted),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(c.region, style: TextStyle(color: k.muted)),
                    onTap: () {
                      store.setWeatherSource('city', city: c);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
          if (store.weatherSource != null)
            TextButton(
              onPressed: () {
                store.setWeatherSource(null);
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: k.muted, padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
              child: Text('Matikan cuaca (${weatherSourceLabel(store)}); langit kembali ikut mood'),
            ),
        ],
      ),
    );
  }
}
