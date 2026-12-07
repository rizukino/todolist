import 'package:beres/data/repository.dart';
import 'package:beres/data/store.dart';
import 'package:beres/domain/recurrence.dart';
import 'package:beres/domain/task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tulis dengan kalimat: list ditebak, langkah masuk satu per satu, tugas lama bisa dirapikan', () async {
    final now = DateTime(2026, 12, 7, 9);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    final kerja = store.lists.firstWhere((l) => l.name == 'Kerja');
    final rumah = store.lists.firstWhere((l) => l.name == 'Pribadi');

    final t = store.addQuick('Masuk kerja jam 8 teng. antara lain cek meta ads, cek konten hari ini, dan cek jadwal shooting');
    expect(t.title, 'Masuk kerja');
    expect(t.listId, kerja.id);
    expect(t.subtasks.map((s) => s.title), ['Cek meta ads', 'Cek konten', 'Cek jadwal shooting']);
    expect(t.dueMinutes, 8 * 60);

    expect(store.addQuick('rapat klien jam 10').listId, kerja.id); // kata lazim untuk Kerja
    expect(store.addQuick('cuci piring').listId, rumah.id);
    expect(store.addQuick('baca buku').listId, store.inbox.id);
    expect(store.addQuick('ke bank, masuk ke list pribadi').listId, rumah.id);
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

  test('satu kalimat panjang jadi tugas ringkas per bidang, pengingat jadi tugas sendiri', () async {
    final now = DateTime(2026, 12, 7, 9);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    final kerja = store.lists.firstWhere((l) => l.name == 'Kerja');
    final rumah = store.lists.firstWhere((l) => l.name == 'Pribadi');
    const kalimat =
        'Jam 6 sore, ntr mau ngecek daftar konten yg mau diupload, konten yg mau diedit, jadwal shooting di eastcoating, '
        'kontak vendor meta ads, benerin meta ads, dan terakhir jemput anak2';
    for (final ingetin in [
      '. Ingetin aku 10 menit sebelom jam 5 pulang kantor untuk jemput anak2',
      ', ingetin aku 10 menit sebelom jam 5 pulang kantor untuk jemput anak2',
    ]) {
      final added = store.addText('$kalimat$ingetin');
      expect(added, hasLength(2));
      final (work, kids) = (added[0], added[1]);
      expect(work.title, 'Cek konten & meta ads');
      expect(work.listId, kerja.id);
      expect(work.dueMinutes, 18 * 60);
      expect(work.subtasks.map((s) => s.title), [
        'Cek konten untuk diupload',
        'Cek konten untuk diedit',
        'Cek jadwal shooting di eastcoating',
        'Kontak vendor meta ads',
        'Benerin meta ads',
      ]);
      expect(work.reminders, isEmpty);
      expect(kids.title, 'Jemput anak-anak');
      expect(kids.listId, rumah.id);
      expect(kids.dueMinutes, 17 * 60);
      expect(kids.reminders, {ReminderOffset.min10});
      expect(kids.subtasks, isEmpty);
    }

    // Tanpa kalimat pengingat, urusan rumah tetap dipisah.
    final split = store.addText('besok kirim invoice ke klien, cuci piring, dan jemput anak jam 3');
    expect(split.map((t) => t.listId).toSet(), {kerja.id, rumah.id});
    // Pengingat tanpa sasaran menempel ke tugasnya.
    final meeting = store.addText('Meeting jam 2. Ingetin 30 menit sebelumnya');
    expect(meeting.single.title, 'Meeting');
    expect(meeting.single.dueMinutes, 14 * 60);
    expect(meeting.single.reminders, {ReminderOffset.min30});
    // Daftar belanja tanpa penanda.
    final belanja = store.addText('beli telur, susu, roti').single;
    expect(belanja.title, 'Belanja');
    expect(belanja.subtasks.map((s) => s.title), ['Telur', 'Susu', 'Roti']);

    // Rapikan tugas lama dengan kalimat yang sama: jadi dua, dan bisa diurungkan.
    final old = Task(id: 'lama2', listId: store.inbox.id, title: '$kalimat. Ingetin aku 10 menit sebelom jam 5 untuk jemput anak2', dueDate: store.today);
    store.save(old);
    final before = store.openTasks.length;
    final (:extra, :undo) = store.tidyTitle(old);
    expect(old.title, 'Cek konten & meta ads');
    expect(extra.single.title, 'Jemput anak-anak');
    expect(store.openTasks.length, before + 1);
    undo();
    expect(store.openTasks.length, before);
    expect(old.subtasks, isEmpty);
  });

  test('kalimat cerita ke catatan, "setelah X" ikut jadwal X, list Pribadi bisa diatur', () async {
    final now = DateTime(2026, 12, 7, 9);
    final store = BeresStore(InMemoryRepository(clock: () => now), clock: () => now)..loadExtras();
    await store.load();
    final pribadi = store.lists.firstWhere((l) => l.name == 'Pribadi');

    final kebab = store.addText('Beli kebab di deket rumah jam 5 sore').single;
    expect(kebab.listId, pribadi.id);
    expect(kebab.dueMinutes, 17 * 60);
    final laundry = store.addText('Aku suka kebab. terus sama sekalian ambil laundry setelah beli kebab').single;
    expect(laundry.title, 'Ambil laundry');
    expect(laundry.listId, pribadi.id);
    expect(laundry.dueMinutes, 17 * 60 + 30, reason: '30 menit setelah beli kebab');
    expect(laundry.notes, 'Aku suka kebab.');

    // Dalam satu ketikan juga jalan, tanggalnya ikut.
    final both = store.addText('Beli martabak besok jam 7 malam. terus sekalian ambil paket setelah beli martabak');
    expect(both.map((t) => t.title), ['Beli martabak', 'Ambil paket']);
    expect(both.last.dueDate, DateTime(2026, 12, 8));
    expect(both.last.dueMinutes, 19 * 60 + 30);

    // Atur list: tambah, ganti nama, hapus (tugasnya pindah ke Inbox).
    final kuliah = store.addList('Kuliah');
    expect(store.addList('kuliah').id, kuliah.id, reason: 'nama sama tidak dobel');
    final tugas = store.addText('kerjain makalah #kuliah').single;
    expect(tugas.listId, kuliah.id);
    store.renameList(kuliah, 'Kampus');
    expect(store.listOf(tugas).name, 'Kampus');
    store.deleteList(store.listOf(tugas));
    expect(store.lists.any((l) => l.name == 'Kampus'), isFalse);
    expect(store.listOf(tugas).isInbox, isTrue);
    expect(store.byId(tugas.id), isNotNull);
  });
}
