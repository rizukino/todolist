import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tulis dengan kalimat: list ditebak, langkah masuk satu per satu, tugas lama bisa dirapikan', () async {
    final now = DateTime(2026, 12, 7, 9);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    final kerja = store.lists.firstWhere((l) => l.name == 'Kerja');
    final rumah = store.lists.firstWhere((l) => l.name == 'Rumah');

    final t = store.addQuick('Masuk kerja jam 8 teng. antara lain cek meta ads, cek konten hari ini, dan cek jadwal shooting');
    expect(t.title, 'Masuk kerja');
    expect(t.listId, kerja.id);
    expect(t.subtasks.map((s) => s.title), ['Cek meta ads', 'Cek konten', 'Cek jadwal shooting']);
    expect(t.dueMinutes, 8 * 60);

    expect(store.addQuick('rapat klien jam 10').listId, kerja.id); // kata lazim untuk Kerja
    expect(store.addQuick('cuci piring').listId, rumah.id);
    expect(store.addQuick('baca buku').listId, store.inbox.id);
    expect(store.addQuick('ke bank, masuk ke list rumah').listId, rumah.id);
    final belanja = store.addQuick('belanja bulanan: telur 28rb, susu, roti');
    expect(belanja.subtasks.first.title, 'Telur');
    expect(belanja.subtasks.first.price, 28000);

    // Tugas lama dengan judul kalimat panjang di Inbox.
    final old = Task(
      id: 'lama',
      listId: store.inbox.id,
      title: 'Masuk kerja teng. ada beberapa list yg harus aku lakuin. antara lain cek meta ads, dan cek konten',
      dueDate: store.today,
    );
    store.save(old);
    final undo = store.tidyFromTitle(old);
    expect(old.title, 'Masuk kerja');
    expect(old.listId, kerja.id);
    expect(old.subtasks, hasLength(2));
    undo();
    expect(old.title, startsWith('Masuk kerja teng. ada beberapa'));
    expect(old.listId, store.inbox.id);
    expect(old.subtasks, isEmpty);
  });
}
