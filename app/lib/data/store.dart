import 'package:flutter/foundation.dart';

import 'dart:convert';

import '../domain/care.dart';
import '../domain/habit.dart';
import '../domain/quick_parse.dart';
import '../domain/recurrence.dart';
import '../domain/streak.dart';
import '../domain/task.dart';
import '../domain/weather.dart';
import '../domain/wellness.dart';
import '../theme/beres_theme.dart';
import 'repository.dart';

/// Satu sumber state aplikasi. Layar mendengarkan lewat ListenableBuilder.
class BeresStore extends ChangeNotifier {
  BeresStore(this.repo, {DateTime Function()? clock, this.persist}) : _clock = clock ?? DateTime.now;

  /// Menyimpan pilihan kecil (tema, onboarding) di perangkat.
  final void Function(String key, String value)? persist;

  final TaskRepository repo;
  final DateTime Function() _clock;

  BeresThemeId theme = BeresThemeId.mekar;

  /// Gaya bahasa (Hangat/Lugas/Tenang), disimpan sebagai tema padanannya di kunci 'gender'
  /// (nama lama, dipertahankan supaya pilihan yang sudah tersimpan terbawa). Tema hanya mengubah tampilan.
  BeresThemeId voice = BeresThemeId.mekar;
  bool onboarded = false;
  String userName = '';
  bool loaded = false;
  List<TaskList> lists = [];
  final List<Task> _tasks = [];
  final List<Habit> habits = [];
  final List<FocusSession> focus = [];

  /// Mood per hari: 1 (paling berat) sampai 5 (paling baik).
  final Map<DateTime, int> moods = {};

  /// Catatan badan per hari (makan, air, tidur, langkah).
  final Map<DateTime, BodyDay> body = {};

  /// Kartu yang ditutup hari ini ('geser', 'napas', 'minum', ...). Berlaku sampai ganti hari.
  final Set<String> _dismissed = {};
  DateTime? _dismissedOn;

  /// Langkah kaki: sensornya ada di HP ini (diisi StepSync), user sudah menyalakannya, dan pembacaan terakhir.
  bool stepsAvailable = false;
  bool stepsOn = false;

  /// Hitung juga saat Beres tertutup (Android, dengan notifikasi kecil yang menetap). Menyala bersama hitung langkah.
  bool stepsBackground = true;
  StepLog? _stepLog;

  /// Cuaca asli untuk pemandangan. [weatherSource]: 'auto' (lokasi perkiraan HP), 'city' (kota pilihan), atau null.
  WeatherNow? weather;
  String? weatherSource;
  City? weatherCity;

  /// Langit pemandangan dari cuaca asli selama datanya belum lebih dari 3 jam; null = ikut mood.
  SceneSky? get sceneSky {
    final w = weather;
    if (weatherSource == null || w == null || !w.freshAt(now)) return null;
    return SceneSky.fromWeather(w, now);
  }

  void setWeather(WeatherNow w) {
    weather = w;
    _saveWeather();
    notifyListeners();
  }

  void setWeatherSource(String? source, {City? city}) {
    weatherSource = source;
    weatherCity = source == 'city' ? city : null;
    if (source == null) weather = null;
    _saveWeather();
    notifyListeners();
  }

  void _saveWeather() => persist?.call(
    'weather_v1',
    jsonEncode({
      'src': weatherSource,
      if (weatherCity case final c?) 'city': {'name': c.name, 'region': c.region, 'lat': c.lat, 'lon': c.lon},
      'now': ?weather?.toJson(),
    }),
  );

  void loadWeather(String? raw) {
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      weatherSource = m['src'] as String?;
      if (m['city'] case {'name': final String n, 'lat': final num lat, 'lon': final num lon} && final Map<String, dynamic> c) {
        weatherCity = (name: n, region: c['region'] as String? ?? '', lat: lat.toDouble(), lon: lon.toDouble());
      }
      if (m['now'] is Map<String, dynamic>) weather = WeatherNow.fromJson(m['now'] as Map<String, dynamic>);
    } catch (_) {}
  }

  /// Pengingat badan (makan, minum air, tidur) dan apakah izin notifikasi sudah pernah diminta.
  CareSettings care = const CareSettings();
  bool notifyAsked = false;

  /// Task berulang yang dicentang -> id kejadian berikutnya yang dibuat, supaya bisa dibatalkan.
  final Map<String, String> _spawned = {};

  DateTime get today => dateOnly(_clock());
  DateTime get now => _clock();

  /// "Selamat Pagi, Salsa Nabila" (tanpa nama kalau belum diisi).
  String get greeting {
    final h = _clock().hour;
    final part = h >= 3 && h < 11
        ? 'Pagi'
        : h < 15 && h >= 11
        ? 'Siang'
        : h < 18 && h >= 15
        ? 'Sore'
        : 'Malam';
    final n = userName.trim();
    return n.isEmpty ? 'Selamat $part' : 'Selamat $part, $n';
  }

  void setName(String name) {
    userName = name;
    persist?.call('name', name.trim());
    notifyListeners();
  }

  Future<void> load() async {
    final (l, t) = await repo.load();
    lists = l;
    _tasks
      ..clear()
      ..addAll(t);
    loaded = true;
    notifyListeners();
  }

  void setTheme(BeresThemeId id) {
    theme = id;
    persist?.call('theme', id.name);
    notifyListeners();
  }

  void setVoice(BeresThemeId v) {
    voice = v;
    persist?.call('gender', v.name);
    notifyListeners();
  }

  /// Onboarding: memilih tema sekaligus gaya bahasa padanannya (bisa diganti terpisah di Saya).
  void chooseTheme(BeresThemeId t) {
    theme = t;
    persist?.call('theme', t.name);
    setVoice(t);
  }

  /// Awalan id tugas contoh bawaan (lihat `_seedId` di repository.dart).
  static const demoIdPrefix = '00000000-0000-4000-8000-';

  /// Bidang yang bisa dipilih saat profiling, dengan tugas pertama yang disiapkan untuk hari ini
  /// dan list tujuannya (null = Inbox).
  static const profileAreas = {
    'kuliah': ('Kuliah', 'Cek tenggat tugas kuliah minggu ini', null),
    'kerja': ('Kerja', 'Tulis 3 prioritas kerja hari ini', 'Kerja'),
    'bisnis': ('Bisnis', 'Cek pesanan dan pembayaran masuk', null),
    'konten': ('Konten', 'Catat 3 ide konten', null),
    'rumah': ('Rumah', 'Beresin satu sudut rumah', 'Pribadi'),
    'selfcare': ('Self-care', 'Jalan kaki 15 menit', null),
  };

  /// Terapkan jawaban profiling. Daftar user mulai kosong: tugas dan mood contoh dibuang,
  /// tidak ada tugas yang ditaruh atas nama user.
  void applyProfile({required Set<String> areas, String? type}) {
    for (final t in [..._tasks.where((t) => t.id.startsWith(demoIdPrefix))]) {
      _remove(t.id);
    }
    moods.removeWhere((d, _) => d != today);
    _saveMoods();
    persist?.call('profile_v1', jsonEncode({'areas': areas.take(3).toList(), 'type': type}));
    notifyListeners();
  }

  /// Angkat satu langkah jadi tugas sendiri, di tanggal dan list yang sama.
  Task promoteStep(Task parent, Subtask step) {
    parent.subtasks.remove(step);
    _sync(repo.upsert(parent));
    final t = Task(
      id: newId(),
      listId: parent.listId,
      title: step.title,
      dueDate: parent.dueDate ?? today,
      completedAt: step.done ? _clock() : null,
      sortOrder: _tasks.length,
    );
    _tasks.add(t);
    _sync(repo.upsert(t));
    notifyListeners();
    return t;
  }

  void finishOnboarding() {
    onboarded = true;
    persist?.call('onboarded', 'true');
    notifyListeners();
  }

  /// Simpan di latar belakang; kegagalan ditangani repository, jangan sampai jadi error tak tertangkap.
  void _sync(Future<void> f) => f.catchError((Object e) => debugPrint('Beres: gagal menyimpan: $e'));

  // ---------- List ----------

  /// List baru dengan warna bergiliran. Nama yang sudah ada dipakai ulang, bukan dibuat dobel.
  TaskList addList(String name) {
    final n = name.trim();
    final same = lists.where((l) => l.name.toLowerCase() == n.toLowerCase()).firstOrNull;
    if (same != null) return same;
    const colors = [ListColor.primary, ListColor.accent, ListColor.tertiary];
    final l = TaskList(id: newId(), name: n.length > 80 ? n.substring(0, 80) : n, color: colors[lists.length % colors.length]);
    lists = [...lists, l];
    _sync(repo.saveList(l, lists.length - 1));
    notifyListeners();
    return l;
  }

  void renameList(TaskList l, String name) {
    final n = name.trim();
    if (n.isEmpty || l.isInbox) return;
    final i = lists.indexWhere((x) => x.id == l.id);
    if (i < 0) return;
    final renamed = TaskList(id: l.id, name: n.length > 80 ? n.substring(0, 80) : n, color: l.color);
    lists = [...lists]..[i] = renamed;
    _sync(repo.saveList(renamed, i));
    notifyListeners();
  }

  /// Hapus list; tugasnya pindah ke Inbox (tidak ikut terhapus).
  void deleteList(TaskList l) {
    if (l.isInbox) return;
    for (final t in _tasks.where((t) => t.listId == l.id)) {
      t.listId = inbox.id;
      _sync(repo.upsert(t));
    }
    lists = lists.where((x) => x.id != l.id).toList();
    _sync(repo.deleteList(l.id));
    notifyListeners();
  }

  /// Nama list untuk teks notifikasi; Inbox tidak disebut.
  String? listNameOf(Task t) {
    final l = listOf(t);
    return l.id == inbox.id ? null : l.name;
  }

  void setCare(CareSettings c) {
    care = c;
    _saveCare();
    notifyListeners();
  }

  void markNotifyAsked() {
    notifyAsked = true;
    _saveCare();
  }

  void _saveCare() => persist?.call('care_v1', jsonEncode({...care.toJson(), 'asked': notifyAsked}));

  void loadCare(String? raw) {
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      care = CareSettings.fromJson(m);
      notifyAsked = m['asked'] == true;
    } catch (_) {}
  }

  TaskList listOf(Task t) => lists.firstWhere((l) => l.id == t.listId, orElse: () => lists.first);
  TaskList get inbox => lists.firstWhere((l) => l.isInbox, orElse: () => lists.first);
  Task? byId(String id) => _tasks.where((t) => t.id == id).firstOrNull;
  Iterable<Task> tasksIn(String listId) => _tasks.where((t) => t.listId == listId);

  /// Hari Ini: yang jatuh tempo sampai hari ini, plus yang selesai hari ini.
  List<Task> get todayTasks {
    final d = today;
    return sortForToday(_tasks.where((t) => t.done ? dateOnly(t.completedAt!) == d && t.isDueOnOrBefore(d) : t.isDueOnOrBefore(d)), d);
  }

  /// Mendatang: 7 hari setelah hari ini, dikelompokkan per tanggal.
  Map<DateTime, List<Task>> get upcoming {
    final d = today, out = <DateTime, List<Task>>{};
    for (var i = 1; i <= 7; i++) {
      final day = DateTime(d.year, d.month, d.day + i);
      final items = _tasks.where((t) => !t.done && t.dueDate != null && dateOnly(t.dueDate!) == day);
      if (items.isNotEmpty) out[day] = sortForToday(items, day);
    }
    return out;
  }

  int daysLate(Task t) => t.dueDate == null ? 0 : today.difference(dateOnly(t.dueDate!)).inDays;

  /// Centang/batal centang. Mengembalikan true kalau semua task Hari Ini jadi selesai.
  bool toggleDone(String id) {
    final t = byId(id);
    if (t == null) return false;
    if (t.done) {
      t.completedAt = null;
      final spawned = _spawned.remove(id);
      if (spawned != null) _remove(spawned);
    } else {
      t.completedAt = _clock();
      if (t.repeat.repeats && t.repeat.isValid) {
        final next = t.nextOccurrence(newId);
        // Kejadian berikutnya mungkin sudah ada (dicentang, aplikasi ditutup, lalu batal centang):
        // pakai yang itu, jangan buat dobel.
        final existing = _tasks
            .where((x) => !x.done && x.id != id && x.title == next.title && x.listId == next.listId && x.dueDate == next.dueDate)
            .firstOrNull;
        if (existing == null) {
          _tasks.add(next);
          _spawned[id] = next.id;
          _sync(repo.upsert(next));
        }
      }
    }
    _sync(repo.upsert(t));
    notifyListeners();
    final todays = todayTasks;
    return todays.isNotEmpty && todays.every((x) => x.done);
  }

  /// Tambah cepat dari satu kalimat: "bayar listrik tiap tgl 20 jam 7 malam #rumah".
  /// Satu ketikan bisa jadi beberapa tugas: kerjaan ke Kerja, urusan anak ke Rumah, pengingat dengan sasaran sendiri
  /// jadi tugas sendiri. Lihat [understand].
  List<Task> addText(String text, {DateTime? day}) {
    final drafts = read(text);
    if (drafts.isEmpty) return const [];
    final added = <Task>[];
    for (final d in drafts) {
      final title = d.title.trim().isEmpty ? text.trim() : d.title.trim();
      final t = Task(
        id: newId(),
        listId: (_listNamed(d.listName) ?? inbox).id,
        title: title.length > 500 ? title.substring(0, 500) : title,
        notes: d.notes,
        dueDate: d.dueDate ?? (day == null ? today : dateOnly(day)),
        dueMinutes: d.minutes,
        reminders: {...d.reminders},
        repeat: d.repeat,
        priority: d.priority ?? Priority.medium,
        sortOrder: _tasks.length,
      );
      _addSteps(t, d.steps);
      _tasks.add(t);
      _sync(repo.upsert(t));
      added.add(t);
    }
    notifyListeners();
    return added;
  }

  /// Baca ketikan jadi draf tugas: list ditebak per bagian, "setelah X" mencari tugas X yang sudah ada.
  /// [except] = tugas yang sedang dirapikan (jangan jadi acuan dirinya sendiri).
  List<TaskDraft> read(String text, {Task? except}) => understand(
    text,
    _clock(),
    listFor: (s) => guessList(parseQuick(s, _clock()), s)?.name,
    known: [
      for (final t in _tasks)
        if (!t.done && t != except && (t.dueDate == null || !dateOnly(t.dueDate!).isBefore(today)))
          (title: t.title, dueDate: t.dueDate, minutes: t.dueMinutes, listName: t.listId == inbox.id ? null : listOf(t).name),
    ],
  );

  /// Tugas pertama dari [addText] (dipakai di tempat yang hanya butuh satu).
  Task addQuick(String text, {DateTime? day}) => addText(text, day: day).first;

  TaskList? _listNamed(String? n) => n == null ? null : lists.where((l) => !l.isInbox && l.name.toLowerCase() == n.toLowerCase()).firstOrNull;

  /// Langkah dari kalimat, satu per satu. Di daftar belanja, harga di ujung ikut terbaca ("telur 28rb").
  void _addSteps(Task t, List<String> steps) {
    for (final step in steps.take(50)) {
      final (name, price) = isShopping(t) ? splitPrice(step) : (step, null);
      t.subtasks.add(Subtask(id: newId(), title: name.length > 300 ? name.substring(0, 300) : name, price: price));
    }
  }

  /// List yang paling cocok: "#kerja" atau "list kerja" dulu, lalu nama list yang disebut di kalimat
  /// ("masuk kerja" -> Kerja, tapi "di deket rumah" bukan list Rumah), lalu kata yang lazim untuk
  /// kerjaan atau urusan pribadi. Null = Inbox.
  TaskList? guessList(QuickParse p, String text) {
    TaskList? named(String n) => lists.where((l) => !l.isInbox && l.name.toLowerCase() == n.toLowerCase()).firstOrNull;
    if (p.listName != null && named(p.listName!) != null) return named(p.listName!);
    final lower = text.toLowerCase();
    final words = RegExp(r'[a-z0-9]+').allMatches(lower).map((m) => m[0]!).toSet();
    for (final l in lists) {
      if (l.isInbox || l.name.trim().isEmpty) continue;
      final at = RegExp('(\\w*)\\s*\\b${RegExp.escape(l.name.toLowerCase())}\\b').firstMatch(lower);
      // Nama list sebagai tempat ("di rumah", "deket kantor") bukan penanda list.
      if (at != null && !_placeWords.contains(at[1])) return l;
    }
    for (final (names, hints) in _listHints) {
      if (!hints.any(words.contains)) continue;
      for (final n in names) {
        if (named(n) case final l?) return l;
      }
    }
    return null;
  }

  static const _placeWords = {'di', 'ke', 'dari', 'deket', 'dekat', 'depan', 'belakang', 'sebelah', 'sekitar', 'samping', 'arah'};

  /// Petunjuk list dari kata yang lazim. Nama pertama yang ada dipakai (Pribadi, lalu Rumah untuk list lama).
  static const _listHints = [
    (
      ['Kerja', 'Kantor'],
      {
        'kantor',
        'meeting',
        'rapat',
        'klien',
        'client',
        'laporan',
        'presentasi',
        'deadline',
        'ads',
        'konten',
        'shooting',
        'email',
        'proposal',
        'invoice',
        'brief',
        'vendor',
      },
    ),
    (['Rumah', 'Pribadi'], {'cuci', 'masak', 'setrika', 'nyapu', 'ngepel', 'galon', 'listrik', 'pdam', 'kamar', 'dapur'}),
    (
      ['Pribadi', 'Rumah', 'Keluarga'],
      {
        'anak',
        'jemput',
        'sekolah',
        'les',
        'laundry',
        'londri',
        'beli',
        'belanja',
        'makan',
        'dokter',
        'gym',
        'olahraga',
        'salon',
        'potong',
        'servis',
        'motor',
        'mobil',
        'bensin',
        'bank',
        'atm',
        'mama',
        'papa',
        'ibu',
        'ayah',
        'istri',
        'suami',
        'pacar',
        'keluarga',
        'arisan',
        'kebab',
        'obat',
        'vitamin',
        'paket',
        'kado',
      },
    ),
  ];

  /// Rapikan tugas lama yang judulnya berupa kalimat panjang: judul, langkah, list, jadwal, pengingat.
  /// Mengembalikan fungsi Urungkan.
  VoidCallback tidyFromTitle(Task t) => tidyTitle(t).undo;

  /// Seperti [addText], untuk tugas yang sudah ada: draf pertama mengisi tugas ini, sisanya jadi tugas baru.
  ({List<Task> extra, VoidCallback undo}) tidyTitle(Task t) {
    final before = (t.title, t.listId, t.notes, t.dueDate, t.dueMinutes, {...t.reminders}, t.priority, [...t.subtasks], t.repeat);
    final drafts = read(t.title, except: t);
    final extra = <Task>[];
    if (drafts.isNotEmpty) {
      final d = drafts.first;
      if (d.title.isNotEmpty) t.title = d.title;
      if (t.listId == inbox.id) t.listId = (_listNamed(d.listName) ?? inbox).id;
      if (d.notes.isNotEmpty) t.notes = t.notes.isEmpty ? d.notes : '${t.notes}\n${d.notes}';
      if (d.dueDate != null) t.dueDate = d.dueDate;
      if (d.minutes != null) t.dueMinutes = d.minutes;
      if (d.repeat.repeats) t.repeat = d.repeat;
      if (d.priority != null) t.priority = d.priority!;
      t.reminders.addAll(d.reminders);
      _addSteps(t, d.steps);
      for (final o in drafts.skip(1)) {
        final n = Task(
          id: newId(),
          listId: (_listNamed(o.listName) ?? inbox).id,
          title: o.title,
          dueDate: o.dueDate ?? t.dueDate,
          dueMinutes: o.minutes,
          reminders: {...o.reminders},
          repeat: o.repeat,
          priority: o.priority ?? Priority.medium,
          sortOrder: _tasks.length,
        );
        _addSteps(n, o.steps);
        _tasks.add(n);
        _sync(repo.upsert(n));
        extra.add(n);
      }
    }
    save(t);
    return (
      extra: extra,
      undo: () {
        for (final n in extra) {
          _remove(n.id);
        }
        t
          ..title = before.$1
          ..listId = before.$2
          ..notes = before.$3
          ..dueDate = before.$4
          ..dueMinutes = before.$5
          ..reminders = before.$6
          ..priority = before.$7
          ..subtasks = before.$8
          ..repeat = before.$9;
        save(t);
      },
    );
  }

  /// Simpan perubahan pada task (setelah diedit di layar detail).
  void save(Task t) {
    _sync(repo.upsert(t));
    notifyListeners();
  }

  /// Hapus dengan kemungkinan undo: kembalikan task untuk [restore].
  Task? delete(String id) {
    final t = byId(id);
    if (t == null) return null;
    _remove(id);
    return t;
  }

  void restore(Task t) {
    _tasks.add(t);
    _sync(repo.upsert(t));
    notifyListeners();
  }

  void _remove(String id) {
    _tasks.removeWhere((t) => t.id == id);
    _sync(repo.delete(id));
    notifyListeners();
  }

  // ---------- Kalender & statistik ----------

  /// Semua tugas yang jatuh tempo pada [day] (belum atau sudah selesai).
  List<Task> tasksOn(DateTime day) => sortForToday(_tasks.where((t) => t.dueDate != null && dateOnly(t.dueDate!) == dateOnly(day)), dateOnly(day));

  bool hasOpenTasksOn(DateTime day) => _tasks.any((t) => !t.done && t.dueDate != null && dateOnly(t.dueDate!) == dateOnly(day));

  /// Mood diisi sekali sehari, paling pas saat hari sudah berjalan: mulai 17.00 atau setelah ada tugas yang beres.
  bool get moodDue => moodOn(today) == null && (now.hour >= 17 || doneOn(today) > 0);

  int doneOn(DateTime day) => _tasks.where((t) => t.completedAt != null && dateOnly(t.completedAt!) == dateOnly(day)).length;

  int focusMinutesOn(DateTime day) => focus.where((f) => dateOnly(f.end) == dateOnly(day)).fold(0, (a, f) => a + f.minutes);

  /// Tanggal yang ada kegiatannya: tugas beres atau sesi fokus.
  Set<DateTime> get activeDays => {
    for (final t in _tasks)
      if (t.completedAt != null) dateOnly(t.completedAt!),
    for (final f in focus) dateOnly(f.end),
  };

  /// Hari beruntun, dengan satu hari libur per pekan.
  Streak get streak => computeStreak(today, activeDays);

  /// 7 hari terakhir sampai hari ini, paling lama dulu.
  List<DateTime> get last7 => [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];

  List<Task> get openTasks => sortForToday(_tasks.where((t) => !t.done), today);

  // ---------- Kebiasaan ----------

  /// Dipanggil sekali saat aplikasi dibuka, dengan isi yang tersimpan (null = belum pernah).
  /// Suara latar Fokus terakhir yang dipilih, dan volumenya.
  String focusSound = 'hening';
  double focusVolume = .7;

  void setFocusAudio(String sound, double volume) {
    focusSound = sound;
    focusVolume = volume;
    persist?.call('focus_audio', jsonEncode({'sound': sound, 'volume': volume}));
  }

  void loadFocusAudio(String? raw) {
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      const known = {'hening', 'hujan', 'hutan', 'ombak', 'kafe'};
      if (known.contains(m['sound'])) focusSound = m['sound'] as String;
      final v = m['volume'];
      if (v is num) focusVolume = v.toDouble().clamp(0, 1);
    } catch (_) {}
  }

  void loadExtras({
    bool habitsClean = true,
    String? habitsJson,
    String? focusJson,
    String? moodsJson,
    String? bodyJson,
    String? dismissJson,
    String? stepsJson,
  }) {
    habits.clear();
    _loadMoods(moodsJson);
    _loadBody(bodyJson);
    _loadDismissed(dismissJson);
    _loadSteps(stepsJson);
    List<T>? decode<T>(String? raw, T Function(Map<String, dynamic>) f, String key) {
      if (raw == null) return null;
      try {
        final list = jsonDecode(raw) as List;
        final out = <T>[];
        for (final m in list) {
          try {
            out.add(f(m as Map<String, dynamic>));
          } catch (_) {}
        }
        return out;
      } catch (_) {
        persist?.call('${key}_rusak', raw); // simpan cadangannya, aplikasi tetap terbuka
        return null;
      }
    }

    final saved = decode(habitsJson, Habit.fromJson, 'habits_v1');
    if (saved != null) {
      // Versi awal mengisi empat kebiasaan contoh dengan riwayat buatan. Dibuang sekali; kebiasaan dipilih sendiri.
      const samples = {'Minum 8 gelas air', 'Olahraga 30 menit', 'Baca 10 halaman', 'Tidur sebelum jam 11'};
      final isSample = saved.length == 4 && saved.every((h) => samples.contains(h.name));
      if (!(isSample && !habitsClean)) habits.addAll(saved);
    }
    if (!habitsClean) {
      persist?.call('habits_clean', 'true');
      _saveHabits();
    }
    final savedFocus = decode(focusJson, FocusSession.fromJson, 'focus_v1');
    focus
      ..clear()
      ..addAll(savedFocus ?? const []);
    if (savedFocus == null && focusJson != null) {
      persist?.call('focus_v1', '[]');
    }
    _refreshAutoHabits();
  }

  // ---------- Mood ----------

  int? moodOn(DateTime day) => moods[dateOnly(day)];

  /// Catat mood [value] (1-5) untuk [day]; memilih mood yang sama lagi menghapusnya.
  void setMood(DateTime day, int value) {
    final d = dateOnly(day);
    if (d.isAfter(today)) return; // mood belum bisa diisi untuk hari yang belum datang
    moods[d] == value ? moods.remove(d) : moods[d] = value.clamp(1, 5);
    _saveMoods();
    notifyListeners();
  }

  void _saveMoods() => persist?.call('moods_v1', jsonEncode({for (final e in moods.entries) e.key.toIso8601String().substring(0, 10): e.value}));

  void _loadMoods(String? raw) {
    moods.clear();
    if (raw == null) {
      // Pengguna lama (sudah onboarding) mulai dengan catatan kosong: jangan karang mood yang tak pernah dia isi.
      if (onboarded) return;
      // Pengguna baru: contoh beberapa hari terakhir supaya baris minggu langsung hidup; hari ini dibiarkan kosong.
      final d = today;
      for (final (back, v) in [(1, 4), (2, 3), (3, 5), (4, 2), (6, 4)]) {
        moods[d.subtract(Duration(days: back))] = v;
      }
      _saveMoods();
      return;
    }
    try {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) {
        final v = e.value;
        if (v is int && v >= 1 && v <= 5) moods[DateTime.parse(e.key)] = v;
      }
    } catch (_) {
      persist?.call('moods_v1_rusak', raw);
    }
  }

  // ---------- Badan, beban, saran ----------

  BodyDay bodyOn(DateTime day) => body[dateOnly(day)] ?? BodyDay();

  /// Ubah catatan badan [day] (hanya hari ini atau yang sudah lewat).
  void updateBody(DateTime day, void Function(BodyDay b) change) {
    final d = dateOnly(day);
    if (d.isAfter(today)) return;
    final b = body[d] ?? BodyDay();
    change(b);
    b.water = b.water.clamp(0, 30);
    b.isEmpty ? body.remove(d) : body[d] = b;
    _saveBody();
    notifyListeners();
  }

  void _saveBody() => persist?.call('body_v1', jsonEncode({for (final e in body.entries) e.key.toIso8601String().substring(0, 10): e.value.toJson()}));

  void _loadBody(String? raw) {
    body.clear();
    if (raw == null) return;
    try {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) {
        try {
          final b = BodyDay.fromJson(e.value as Map<String, dynamic>);
          if (!b.isEmpty) body[DateTime.parse(e.key)] = b;
        } catch (_) {}
      }
    } catch (_) {
      persist?.call('body_v1_rusak', raw);
    }
  }

  void setStepsAvailable(bool v) {
    stepsAvailable = v;
    notifyListeners();
  }

  void enableSteps() {
    stepsOn = true;
    _saveSteps();
    notifyListeners();
  }

  /// Catat pembacaan sensor langkah; langkah hari ini masuk ke catatan badan.
  void recordSteps(double reading) {
    final (log, steps) = stepUpdate(_stepLog, today, reading);
    _stepLog = log;
    _saveSteps();
    updateBody(today, (b) => b.steps = steps);
  }

  void setStepsBackground(bool v) {
    stepsBackground = v;
    _saveSteps();
    notifyListeners();
  }

  /// Langkah per hari dari layanan hitung langkah ('2026-12-07' -> 4210).
  void applyStepDays(Map<String, int> days) {
    var changed = false;
    for (final e in days.entries) {
      final d = DateTime.tryParse(e.key);
      if (d == null || d.isAfter(today)) continue;
      final b = body[dateOnly(d)];
      if (b?.steps == e.value) continue;
      (body[dateOnly(d)] ??= BodyDay()).steps = e.value;
      changed = true;
    }
    if (!changed) return;
    _saveBody();
    notifyListeners();
  }

  void _saveSteps() => persist?.call('steps_v1', jsonEncode({'on': stepsOn, 'bg': stepsBackground, 'log': ?_stepLog?.toJson()}));

  void _loadSteps(String? raw) {
    stepsOn = false;
    stepsBackground = true;
    _stepLog = null;
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      stepsOn = m['on'] == true;
      stepsBackground = m['bg'] != false;
      if (m['log'] is Map<String, dynamic>) _stepLog = StepLog.fromJson(m['log'] as Map<String, dynamic>);
    } catch (_) {}
  }

  /// Beban tugas terbuka yang jatuh tempo sampai hari ini.
  double get todayLoad => dayLoad(todayTasks, today);
  LoadLevel get todayLevel => loadLevel(todayLoad);

  /// Beban yang direncanakan untuk [day] (semua tugas bertenggat hari itu, dihitung seolah belum beres). Untuk pola.
  double plannedLoadOn(DateTime day) =>
      _tasks.where((t) => t.dueDate != null && dateOnly(t.dueDate!) == dateOnly(day)).fold(0.0, (a, t) => a + taskLoad(t, day, ignoreDone: true));

  List<MoodPattern> get patterns => findPatterns(today: today, moods: moods, body: body, focus: focus, loadOn: plannedLoadOn);

  bool isDismissed(String key) => _dismissedOn == today && _dismissed.contains(key);

  void dismiss(String key) {
    if (_dismissedOn != today) {
      _dismissed.clear();
      _dismissedOn = today;
    }
    _dismissed.add(key);
    persist?.call('dismiss_v1', jsonEncode({'d': today.toIso8601String().substring(0, 10), 'k': _dismissed.toList()}));
    notifyListeners();
  }

  void _loadDismissed(String? raw) {
    _dismissed.clear();
    _dismissedOn = null;
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      _dismissedOn = DateTime.parse(m['d'] as String);
      _dismissed.addAll((m['k'] as List).whereType<String>());
    } catch (_) {}
  }

  /// Tawaran hari berat: tugas yang bisa digeser, atau kosong kalau tidak perlu ditawarkan.
  List<Task> get heavyDayOffer {
    final m = moodOn(today);
    if (m == null || m > 2 || isDismissed('geser') || todayLevel != LoadLevel.padat) return const [];
    return tasksToShift(todayTasks, today);
  }

  /// Saran kecil hari ini, atau null.
  Nudge? nudgeNow() => pickNudge(
    now: _clock(),
    mood: moodOn(today),
    body: body[today],
    load: todayLevel,
    focusedToday: focusMinutesOn(today) > 0,
    dismissed: {
      for (final n in Nudge.values)
        if (isDismissed(n.name)) n,
    },
  );

  /// Geser tugas ke besok (jam tetap). Mengembalikan tenggat lama untuk [undoShift].
  Map<String, DateTime?> shiftToTomorrow(Iterable<Task> tasks) {
    final before = <String, DateTime?>{};
    final tomorrow = today.add(const Duration(days: 1));
    for (final t in tasks) {
      final x = byId(t.id);
      if (x == null || x.done) continue;
      before[x.id] = x.dueDate;
      x.dueDate = tomorrow;
      _sync(repo.upsert(x));
    }
    notifyListeners();
    return before;
  }

  void undoShift(Map<String, DateTime?> before) {
    for (final e in before.entries) {
      final x = byId(e.key);
      if (x == null) continue;
      x.dueDate = e.value;
      _sync(repo.upsert(x));
    }
    notifyListeners();
  }

  void _saveHabits() => persist?.call('habits_v1', jsonEncode([for (final h in habits) h.toJson()]));

  /// Centang/batal centang. False kalau harinya tercentang dari catatan Badan (tidak bisa dibatalkan di sini).
  bool toggleHabit(String id, [DateTime? day]) {
    final h = habits.firstWhere((h) => h.id == id), d = dateOnly(day ?? today);
    if (h.autoOn(d) && !h.done.contains(d)) return false;
    h.done.contains(d) ? h.done.remove(d) : h.done.add(d);
    _saveHabits();
    notifyListeners();
    return true;
  }

  /// Ukuran Badan untuk kebiasaan otomatis terpenuhi di [b].
  static bool _autoMet(String auto, BodyDay b) => switch (auto) {
    'water8' => b.water >= 8,
    'steps5k' => (b.steps ?? 0) >= 5000,
    'sleep7' => (b.sleep ?? 0) >= 7,
    _ => false,
  };

  void _refreshAutoHabits() {
    for (final h in habits) {
      final a = h.auto;
      h.autoDone = a == null
          ? {}
          : {
              for (final e in body.entries)
                if (_autoMet(a, e.value)) e.key,
            };
    }
  }

  /// Tawaran "jadikan kebiasaan": ukuran Badan yang terpenuhi di 4 dari 7 hari terakhir dan belum jadi kebiasaan.
  List<({String auto, String name, int icon, int days})> get habitOffers => [
    for (final e in habitAutos.entries)
      if (!habits.any((h) => h.auto == e.key) && !isDismissed('habit_${e.key}'))
        if (last7.where((d) => _autoMet(e.key, bodyOn(d))).length case final n when n >= 4) (auto: e.key, name: e.value.name, icon: e.value.icon, days: n),
  ];

  @override
  void notifyListeners() {
    _refreshAutoHabits();
    super.notifyListeners();
  }

  void addHabit(String name, int icon, {String? auto}) {
    habits.add(Habit(id: newId(), name: name.trim(), icon: icon, auto: auto));
    _saveHabits();
    notifyListeners();
  }

  /// Hapus kebiasaan; kembalikan posisinya supaya bisa dibatalkan dengan [restoreHabit].
  int removeHabit(String id) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i >= 0) habits.removeAt(i);
    _saveHabits();
    notifyListeners();
    return i;
  }

  void restoreHabit(Habit h, int index) {
    habits.insert(index.clamp(0, habits.length), h);
    _saveHabits();
    notifyListeners();
  }

  // ---------- Fokus ----------

  void addFocus(int minutes, {String? taskTitle}) {
    focus.add(FocusSession(end: _clock(), minutes: minutes, taskTitle: taskTitle));
    persist?.call('focus_v1', jsonEncode([for (final f in focus) f.toJson()]));
    notifyListeners();
  }
}
