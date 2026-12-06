import 'package:beres/audio/ambient.dart';
import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/ui/tabs.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake implements AmbientBackend {
  final calls = <String>[];
  double lastVolume = -1;
  @override
  Future<void> play(String key, double volume) async => calls.add('play $key');
  @override
  Future<void> setVolume(double volume) async => lastVolume = volume;
  @override
  Future<void> stop() async => calls.add('stop');
}

void main() {
  late _Fake fake;
  setUp(() {
    fake = _Fake();
    Ambient.backendFactory = () => fake;
  });
  tearDown(() => Ambient.backendFactory = SilentBackend.new);

  testWidgets('memilih suara saat belum mulai: contoh 4 detik lalu memudar dan berhenti', (tester) async {
    final t = FocusTimer();
    t.setSound('hujan');
    await tester.pump(const Duration(seconds: 2));
    expect(fake.calls, ['play hujan']);
    expect(fake.lastVolume, greaterThan(0));
    await tester.pump(const Duration(seconds: 3));
    expect(fake.calls, ['play hujan', 'stop']);
    t.dispose();
  });

  testWidgets('selama sesi suara berputar; jeda dan berhenti mematikannya; Hening tidak memutar apa pun', (tester) async {
    final t = FocusTimer()..sound = 'ombak';
    t.start();
    await tester.pump(const Duration(seconds: 6));
    expect(fake.calls, ['play ombak']); // tidak berhenti sendiri seperti contoh
    t.pause();
    await tester.pump(const Duration(seconds: 1));
    expect(fake.calls.last, 'stop');
    t.setSound('hening');
    t.start();
    await tester.pump(const Duration(seconds: 1));
    expect(fake.calls.where((c) => c.startsWith('play')).length, 1);
    t.stop();
    t.dispose();
  });

  test('pilihan suara dan volume tersimpan dan terbaca lagi', () {
    final saved = <String, String>{};
    final s = BeresStore(InMemoryRepository(), persist: (k, v) => saved[k] = v)..setFocusAudio('kafe', .4);
    final again = BeresStore(InMemoryRepository())..loadFocusAudio(saved['focus_audio']);
    expect(again.focusSound, 'kafe');
    expect(again.focusVolume, .4);
    expect(s.focusSound, 'kafe');
    final junk = BeresStore(InMemoryRepository())..loadFocusAudio('{"sound":"drum","volume":9}');
    expect(junk.focusSound, 'hening');
    expect(junk.focusVolume, 1);
  });
}
