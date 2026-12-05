# Spec MVP: Aplikasi To-Do "Beres" (nama sementara)

> To-do list untuk iOS, Android, dan web yang **tampilannya terasa "punya aku"**: tema, gaya bahasa, dan selebrasinya menyesuaikan pilihan user sejak layar pertama.

Status: Draft 1 · Desember 2026

---

## 1. Masalah

Aplikasi to-do yang ada terasa **dingin dan generik**. Tampilannya sama untuk semua orang, isinya cuma kotak centang, dan nggak ada yang bikin pengen balik besok. Akibatnya kebanyakan orang berhenti pakai dalam 1–2 minggu dan balik ke catatan di HP atau chat ke diri sendiri.

**Taruhan kita:** kalau aplikasi terasa personal sejak menit pertama (tema yang cocok, bahasa yang akrab, selebrasi yang memuaskan) dan task-nya lebih dari sekadar centang, orang akan bertahan lebih lama.

## 2. Target user: usia 20–40an

| Segmen | Contoh kebutuhan |
|---|---|
| **20-an:** mahasiswa tingkat akhir, pekerja awal | Tugas, skripsi, kerjaan, bayar kos, nabung |
| **30-an:** pekerja mapan, baru berkeluarga | Kerjaan + urusan rumah, tagihan bulanan, jadwal anak |
| **40-an:** pekerja senior, orang tua | Banyak tanggung jawab rutin, tagihan, urusan keluarga dan sekolah anak |

- HP jadi alat utama; laptop (web) dibuka waktu kerja.
- **Akibatnya ke desain:**
  - **Pengulangan dan pengingat** jadi fitur paling penting, karena makin bertambah usia makin banyak urusan rutin.
  - Gaya bahasa **akrab tapi dewasa**: tidak terlalu alay, tetap enak untuk usia 40-an.
  - Tulisan harus tetap nyaman dibaca saat user memperbesar ukuran font di HP (dukung ukuran font sistem sampai 200%).

## 3. Tujuan MVP

| # | Tujuan | Ukurannya |
|---|---|---|
| G1 | Onboarding cepat dan langsung terasa personal | ≥ 80% user baru selesai onboarding; waktu sampai task pertama < 60 detik |
| G2 | User langsung merasakan manfaatnya di hari pertama | ≥ 50% user baru buat ≥ 3 task **dan** menyelesaikan ≥ 1 task di hari pertama |
| G3 | User balik lagi | Retensi D7 ≥ 25%, D30 ≥ 12% |
| G4 | Tema benar-benar berpengaruh | Retensi D7 per tema dibandingkan; < 15% user ganti tema di minggu pertama (tanda tebakan awal sudah pas) |
| G5 | Stabil di 3 platform | Crash-free session ≥ 99,5%; sync antar perangkat < 5 detik saat online |

## 4. Bukan target MVP (non-goals)

- **Kolaborasi, share list, dan bagi tugas.** Butuh sistem izin dan sync real-time multi-user. Masuk Fase 3.
- **Maskot atau peliharaan virtual, poin, level.** Seru, tapi butuh banyak aset dan balancing. Validasi dulu apakah tema saja sudah menaikkan retensi.
- **Fitur AI** (pecah task, saran). Biaya per request dan belum terbukti dibutuhkan.
- **Habit tracker dan Pomodoro.** Itu produk tersendiri; MVP fokus ke task.
- **Monetisasi.** Semua gratis dulu, tapi data model disiapkan untuk tema premium (lihat P2).

## 5. User stories (urut prioritas)

**User baru**
1. Sebagai user baru, aku mau milih gender di awal supaya tampilan aplikasi langsung terasa cocok buatku.
2. Sebagai user yang nggak mau menyebut gender, aku tetap bisa lanjut dan dapat tema netral yang sama bagusnya.
3. Sebagai user, aku mau ganti tema kapan saja karena seleraku belum tentu sama dengan tebakan dari gender.

**User harian**
4. Sebagai mahasiswa, aku mau nambah task secepat mungkin supaya ide nggak hilang sebelum dicatat.
5. Sebagai pekerja, aku mau lihat semua yang harus beres hari ini di satu layar supaya tahu mulai dari mana.
6. Sebagai user, aku mau dapat pengingat di jam yang aku pilih supaya nggak lupa deadline.
7. Sebagai user, aku mau task yang berulang (bayar kos tiap tanggal 1, laporan tiap Jumat) muncul sendiri supaya nggak perlu input ulang.
8. Sebagai user, aku mau memecah task besar jadi langkah kecil supaya nggak kewalahan dan kelihatan progresnya.
9. Sebagai user, aku mau mengelompokkan task ke list (Kuliah, Kerja, Rumah) supaya urusan nggak campur aduk.
10. Sebagai user, aku mau buka task yang sama di HP dan laptop supaya bisa lanjut di mana saja.
11. Sebagai user yang sinyalnya putus-putus, aku tetap bisa nambah dan centang task tanpa internet.

**Kasus khusus**
12. Sebagai user baru tanpa task, aku mau layar kosong yang mengajak, bukan yang bikin bingung.
13. Sebagai user yang telat ngerjain, aku mau task lewat deadline ditandai jelas tanpa terasa dimarahi.
14. Sebagai user, aku mau hapus akun dan semua dataku sendiri dari dalam aplikasi.

## 6. Kebutuhan

### P0: Wajib ada saat rilis

**A. Onboarding dan tema**
- Layar pilih gender: **Perempuan / Laki-laki / Nggak mau sebut**, dengan **pratinjau tema langsung** di layar itu juga.
- Pemetaan default: Perempuan → **Mekar**, Laki-laki → **Tangguh**, Nggak mau sebut → **Kalem**.
- Teks di bawah pilihan: *"Tenang, tema bisa diganti kapan aja di Pengaturan."*
- Login dilakukan **setelah** pilih tema, jadi kesan pertama user sudah bernuansa tema pilihannya.
- Tema bisa diganti di Pengaturan, dan perubahannya langsung terlihat tanpa restart.
- ✅ Diterima jika: user baru bisa masuk ke layar Hari Ini dalam ≤ 4 ketukan setelah login; ganti tema mengubah warna, font, ilustrasi, dan teks seketika.

**B. Akun dan sync**
- Login dengan Google, Apple, dan email (magic link), lewat Supabase Auth.
  - *Catatan teknis:* App Store mewajibkan Sign in with Apple kalau aplikasi menawarkan login Google.
- Data tersinkron di iOS, Android, dan web.
- **Mobile bisa offline:** tambah, edit, dan centang tetap jalan tanpa internet, lalu sync otomatis saat online. Kalau ada konflik, perubahan terakhir yang menang (berdasarkan `updated_at`).
- Hapus akun dari dalam aplikasi (wajib di App Store) beserta semua datanya.
- ✅ Diterima jika: task yang dibuat offline muncul di web ≤ 5 detik setelah HP online lagi; tidak ada task yang hilang saat dua perangkat mengedit task yang berbeda.

**C. Task**
- Tambah cepat: kolom input yang selalu ada di bawah layar. Ketik lalu Enter langsung jadi task di list yang sedang aktif.
- Isi task: judul, catatan, list, **tanggal + jam (opsional)**, **pengingat**, **prioritas (Tinggi / Sedang / Rendah)**, **subtask**, dan **pengulangan**.
- Pengulangan: harian, mingguan (pilih hari), bulanan (pilih tanggal), atau tiap N hari. Saat task berulang dicentang, kejadian berikutnya otomatis dibuat.
- Subtask punya centang sendiri; di kartu task tampil progresnya ("2/5").
- Hapus task bisa di-**undo** selama 5 detik.
- ✅ Diterima jika: task "Bayar kos" tiap tanggal 1 yang dicentang pada 1 Jan langsung punya kejadian 1 Feb; pengingat tetap berbunyi walau HP offline (dijadwalkan sebagai notifikasi lokal).

**D. List**
- Buat, ubah nama, kasih emoji dan warna, ubah urutan, arsipkan.
- Ada list bawaan "Inbox" yang tidak bisa dihapus.

**E. Tampilan**
- **Hari Ini:** task dengan tanggal hari ini atau yang sudah lewat. Yang lewat ditaruh di atas dengan penanda lembut, bukan merah marah.
- **Mendatang:** dikelompokkan per hari untuk 7 hari ke depan, lalu "Nanti".
- **Per list:** isi satu list, task selesai bisa dilipat.
- Urutan bawaan: yang lewat deadline → prioritas → jam.

**F. Rasa per tema (pembeda utama)**
- **Animasi selebrasi** saat task selesai, dan **selebrasi besar** saat semua task Hari Ini beres.
- **Gaya bahasa** per tema untuk empty state, notifikasi, dan pesan selebrasi (contoh di bagian 7).
- Getaran ringan (haptic) saat mencentang di mobile.
- Animasi menghormati setelan "kurangi gerakan" di sistem.

### P1: Segera setelah rilis

- **Tambah task pakai kalimat biasa dalam bahasa Indonesia:** "rapat klien besok jam 3", "bayar listrik tiap tanggal 20" langsung terisi tanggal, jam, dan pengulangannya.
- Label (tag) lintas list.
- Kalender bulanan.
- Pencarian.
- Widget home screen (Hari Ini) untuk Android dan iOS.
- Notifikasi di web (web push).
- Rekap mingguan: "Minggu ini kamu beresin 34 task 🎉".
- Template list: tagihan bulanan, belanja bulanan, packing liburan, persiapan anak sekolah.

### P2: Belum dibangun, tapi desainnya jangan sampai menghalangi

- Share list dan bagi tugas → setiap tabel sudah punya `owner_id`, jangan menganggap satu list selalu milik satu user.
- Tema tambahan atau tema premium → tema disimpan sebagai **ID + paket token**, bukan dikunci ke gender.
- Habit tracker, Pomodoro, maskot → tabel `task_events` (task dibuat, selesai, diubah) disiapkan sejak awal sebagai dasar statistik dan gamifikasi.
- Mode tamu tanpa login.

## 7. Sistem tema

Tema adalah **paket token**, dan seluruh UI membaca token dari tema yang aktif. Jadi aplikasinya cuma satu, tidak ada dua versi aplikasi.

| Token | Mekar (girly) | Tangguh (cowok) | Kalem (netral) |
|---|---|---|---|
| Warna | Pink pastel, peach, lilac, latar krem hangat | Navy gelap, biru elektrik, aksen oranye | Hijau sage, pasir, abu hangat |
| Font judul | Bulat dan ramah | Tegas, sedikit condensed | Bersih dan seimbang |
| Sudut | Sangat bulat (20–24) | Tegas (6–8) | Sedang (12–14) |
| Ilustrasi | Bunga, awan, bintang kecil | Garis geometris, roket, petir | Daun, matahari, bentuk organik |
| Selebrasi | Kelopak bunga + sparkle ✨ | Ledakan percikan + roket 🚀 | Konfeti lembut 🌿 |
| Bunyi notifikasi | Ting lembut | Klik mantap | Nada kayu |

> Arah visual di atas hanya titik awal. Palet, font, dan ilustrasi final ditentukan di tahap desain berikutnya.

**Contoh gaya bahasa**

| Momen | Mekar | Tangguh | Kalem |
|---|---|---|---|
| Hari Ini kosong | "Hari ini masih kosong nih. Mau mulai dari yang kecil dulu? 🌸" | "Belum ada misi hari ini. Tambahkan satu, langsung jalan." | "Hari yang lapang. Tambahkan satu hal yang penting." |
| Semua task beres | "Yay, semua beres! Kamu keren banget hari ini ✨" | "Semua misi tuntas. Mantap!" | "Semua selesai. Saatnya istirahat." |
| Pengingat | "Psst, jangan lupa: *Bayar kos* 💌" | "Saatnya eksekusi: *Bayar kos*" | "Pengingat: *Bayar kos*" |
| Task lewat deadline | "Yang ini kelewat dikit, nggak apa-apa kok" | "Ketinggalan satu, kejar sekarang" | "Lewat tenggat, bisa dijadwalkan ulang" |

## 8. Daftar layar MVP

1. Selamat datang
2. Pilih gender + pratinjau tema
3. Login
4. **Hari Ini** (layar utama)
5. Mendatang
6. Daftar list + isi list
7. Detail task (sheet dari bawah di mobile, panel samping di web)
8. Atur pengulangan dan pengingat
9. Pengaturan (tema, notifikasi, akun, hapus akun)
10. Empty state dan selebrasi untuk tiap tema

**Navigasi:**
- Mobile: tab bawah (Hari Ini · Mendatang · List) + kolom tambah cepat.
- Web: sidebar kiri, isi task di tengah, detail task di panel kanan.

## 9. Data model kasar (Supabase / Postgres)

```
profiles     id (= auth.uid), display_name, theme_id, gender (nullable), timezone, created_at
lists        id, owner_id, name, emoji, color, sort_order, is_inbox, archived_at, updated_at
tasks        id, owner_id, list_id, title, notes, priority (0-2),
             due_date, due_time (nullable), remind_at (timestamptz, nullable),
             recurrence_rule (RRULE, nullable), completed_at, sort_order,
             updated_at, deleted_at (soft delete untuk sync)
subtasks     id, task_id, title, is_done, sort_order, updated_at
task_events  id, owner_id, task_id, type (created|completed|updated), at
```

- **RLS di semua tabel:** user hanya bisa membaca dan menulis baris yang `owner_id = auth.uid()`.
- **Pengulangan:** disimpan sebagai RRULE standar. Saat task dicentang, klien membuat baris task berikutnya.
- **Pengingat:** dijadwalkan sebagai notifikasi lokal di perangkat, supaya tetap jalan saat offline. Server tidak mengirim push di MVP.
- **Gender:** cukup dipakai untuk memilih tema awal. Lebih baik **tidak disimpan** kalau memang tidak dipakai untuk hal lain (prinsip data seminimal mungkin, sejalan dengan UU PDP).

## 10. Metrik dan cara ukur

| Jenis | Metrik | Target sukses | Target stretch |
|---|---|---|---|
| Cepat terlihat | Onboarding selesai | 80% | 90% |
| Cepat terlihat | Aktivasi hari pertama (≥ 3 task dibuat + ≥ 1 selesai) | 50% | 65% |
| Cepat terlihat | Waktu sampai task pertama | < 60 detik | < 30 detik |
| Butuh waktu | Retensi D7 | 25% | 35% |
| Butuh waktu | Retensi D30 | 12% | 20% |
| Butuh waktu | Rata-rata task selesai per user aktif per minggu | 10 | 20 |

- Sumber data: tabel `task_events` + event analytics (onboarding, ganti tema).
- Dievaluasi pada minggu ke-1, ke-4, dan ke-8 setelah rilis, dipecah per tema.

## 11. Pertanyaan terbuka

| Pertanyaan | Siapa yang jawab | Menghalangi? |
|---|---|---|
| Nama aplikasi final ("Beres" hanya nama sementara) | Kamu | Tidak (tapi perlu sebelum rilis di store) |
| Stack: Compose Multiplatform atau Flutter? | Engineering | **Ya**, sebelum mulai coding |
| Web cukup PWA (bisa di-install, offline dasar) atau web app biasa? | Engineering | Tidak |
| Bahasa: Indonesia saja atau Indonesia + Inggris sejak MVP? | Kamu | Tidak (tapi teks wajib dipisah dari kode sejak awal) |
| Gender disimpan atau tidak? | Kamu + legal | Tidak |
| Rencana monetisasi nanti (iklan / premium / tema berbayar)? | Kamu | Tidak |

## 12. Tahapan

| Fase | Isi | Perkiraan (1 developer) |
|---|---|---|
| 0. Desain | Arah visual 3 tema, desain 4 layar utama, design token | 1–2 minggu |
| 1. Fondasi | Setup proyek, Supabase + RLS, login, sistem tema | 2 minggu |
| 2. Inti | Task, list, subtask, pengulangan, pengingat, 3 tampilan | 3–4 minggu |
| 3. Rasa + offline | Selebrasi, gaya bahasa, haptic, offline + sync | 2 minggu |
| 4. Rilis | Beta tertutup (TestFlight + Play internal testing), perbaikan, upload ke store | 1–2 minggu |

**Total sekitar 9–12 minggu.**

Ketergantungan yang perlu diperhatikan:
- Akun Apple Developer ($99/tahun) dan Google Play Console ($25 sekali bayar).
- Review App Store biasanya 1–3 hari per kiriman.
