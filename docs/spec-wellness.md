# Spec: Beres jadi teman harian (beban, badan, napas, pola)

Status: Draft 1, Desember 2026. Melanjutkan `spec-mvp.md`.

---

## 1. Masalah

Beres sudah mencatat tugas dan mood, tapi belum *melakukan* apa-apa dengan keduanya. Di hari yang padat dan berat, user tetap disodori daftar yang sama panjangnya, dan tidak ada yang mengingatkan hal dasar seperti makan, minum, atau bergerak. Tanpa itu, Beres terasa seperti buku catatan yang cantik, bukan teman yang menolong. Layar kenalan juga masih putih polos, jadi kesan pertamanya datar.

**Taruhan:** kalau Beres bisa membaca seberapa padat harimu, menawarkan bantuan yang konkret (geser tugas, napas 2 menit, jalan 10 menit), dan menunjukkan pola yang benar-benar berasal dari datamu, user punya alasan untuk membukanya setiap hari.

## 2. Tujuan

1. **Kesan pertama:** ≥ 80% user baru menyelesaikan kenalan (sekarang belum diukur; patokan awal).
2. **Check-in badan dipakai:** ≥ 40% user aktif mengisi minimal satu hal (makan, air, tidur) di 4 dari 7 hari.
3. **Tawaran hari berat diterima:** ≥ 25% tawaran "geser ke besok" diterima, dan tidak lebih dari 10% dibatalkan lewat Urungkan.
4. **Retensi:** D7 naik dari target MVP 25% ke 30%.

## 3. Bukan tujuan (versi ini)

- **GPS dan lokasi:** tidak dipakai sama sekali. Izin lokasi latar belakang hampir pasti ditolak Play Store untuk tujuan ini, boros baterai, dan termasuk data pribadi berisiko di UU PDP.
- **Hitung kalori:** butuh database makanan Indonesia dan pencatatan yang melelahkan. Diganti cek makan teratur satu ketukan.
- **AI atau server untuk saran:** semua pola dihitung di HP dari data user sendiri. Tidak ada data kesehatan yang dikirim ke mana pun.
- **Saran medis:** Beres tidak mendiagnosis. Kalimat saran berupa ajakan ringan, bukan resep.
- **Health Connect atau jam tangan:** menyusul (P2).

## 4. Cerita pengguna

- Sebagai pekerja dengan hari padat, aku ingin tahu seberapa berat hariku dibanding biasanya, supaya aku bisa memutuskan mana yang perlu digeser.
- Sebagai orang yang sedang drop, aku ingin Beres menawarkan untuk memindahkan beberapa tugas ke besok, supaya hari ini terasa bisa dijalani.
- Sebagai orang yang sering lupa makan dan minum, aku ingin mencatatnya dengan satu ketukan, supaya tidak jadi tugas tambahan.
- Sebagai orang yang baru selesai sesi fokus, aku ingin jeda napas singkat yang dipandu, supaya bisa lanjut tanpa tegang.
- Sebagai user lama, aku ingin melihat pola dari hari-hariku (kapan mood turun, kapan paling fokus), supaya aku bisa mengatur minggu depan.
- Sebagai user baru, aku ingin layar kenalan yang langsung menunjukkan duniaku terbentuk, supaya sejak awal terasa "punya aku".
- **Kasus tepi:** belum ada data (pola tidak tampil, bukan angka nol yang menyesatkan); web (langkah tidak tersedia, kartunya tidak menampilkan langkah); huruf 200%; animasi dikurangi.

## 5. Kebutuhan

### P0: harus ada

**A. Beban hari ini**

Skor beban untuk satu hari dihitung dari tugas yang jatuh tempo sampai hari itu dan belum beres:

| Bagian | Poin |
|---|---|
| Setiap tugas | 1 |
| Prioritas penting | +1 |
| Lewat tenggat | +0,5 |
| Langkah (subtask) belum beres | +0,25 per langkah, maksimal +1 per tugas |
| Jam tenggat 19.00 ke atas | +0,5 |

Tingkatnya: **Ringan** di bawah 4, **Sedang** 4 sampai 7, **Padat** di atas 7.

- [ ] Tingkat beban tampil di kartu rencana Hari ini, sebagai teks, bukan hanya warna.
- [ ] Tugas yang sudah beres tidak ikut dihitung, jadi bebannya turun saat tugas dicentang.

**B. Tawaran hari berat**

- Given beban hari ini Padat dan mood hari ini 1 atau 2,
- When user membuka Hari ini,
- Then muncul kartu "Hari ini berat. Geser N tugas ke besok?" dengan tombol **Geser ke besok** dan **Biarkan**.
- [ ] Tugas yang digeser dipilih dari yang tidak penting, tidak lewat tenggat, dan tidak berulang. Urutannya: tanpa jam dulu, lalu yang langkahnya paling sedikit. Maksimal 3, berhenti begitu bebannya turun ke Sedang.
- [ ] Nama tugas yang akan digeser tertulis di kartu sebelum user setuju.
- [ ] Setelah digeser, muncul snackbar dengan tombol **Urungkan**.
- [ ] Kalau user memilih **Biarkan**, kartu tidak muncul lagi hari itu.
- [ ] Kalimatnya tidak menghakimi dan mengikuti gaya bahasa yang dipilih.

**C. Badan hari ini (check-in satu ketukan)**

- [ ] Kartu di Hari ini berisi tiga tombol makan (Pagi, Siang, Malam): ketuk untuk menandai, ketuk lagi untuk batal.
- [ ] Penghitung air: ketuk untuk +1 gelas, tombol kecil untuk −1, target 8 gelas tergambar sebagai gelas-gelas kecil.
- [ ] Tidur semalam: pilih satu dari Kurang dari 5, 5, 6, 7, 8, 9+ jam, sekali sehari.
- [ ] Data disimpan per tanggal di `body_v1` dan tampil juga di recap mingguan.
- [ ] Kartu ini hanya untuk hari ini dan hari yang sudah lewat, tidak untuk hari depan.

**D. Saran dari pola**

Dihitung dari 28 hari terakhir. Sebuah pola hanya tampil kalau pembandingnya cukup, sesuai Honest Mood Rule:

| Pola | Syarat data | Kalimat contoh |
|---|---|---|
| Beban vs mood | ≥ 3 hari Padat dan ≥ 3 hari tidak Padat, semuanya ber-mood; selisih ≥ 0,8 | "Di hari padat, mood-mu rata-rata 1,2 lebih rendah." |
| Jam paling fokus | ≥ 5 sesi fokus; satu jendela 2 jam berisi ≥ 40% sesi | "Kamu paling sering fokus jam 09.00 sampai 11.00." |
| Air vs mood | ≥ 3 hari dengan 6 gelas atau lebih dan ≥ 3 hari kurang; selisih ≥ 0,6 | "Di hari minummu cukup, mood-mu cenderung lebih baik." |
| Tidur vs mood | ≥ 3 hari tidur 7 jam atau lebih dan ≥ 3 hari kurang; selisih ≥ 0,6 | "Tidur 7 jam ke atas, mood-mu besoknya lebih baik." |
| Makan teratur vs mood | ≥ 3 hari makan 3 kali dan ≥ 3 hari 1 kali atau kurang; selisih ≥ 0,6 | "Di hari makanmu teratur, mood-mu lebih stabil." |

- [ ] Di Saya ada kartu **Pola kamu** yang memuat semua pola yang syaratnya terpenuhi, atau satu kalimat jujur kalau belum ada ("Isi mood dan badan beberapa hari lagi, polanya muncul di sini.").

**E. Saran hari ini (aksi kecil)**

Paling banyak satu kartu saran di Hari ini, dipilih dari aturan pertama yang cocok:

1. Mood 1 atau 2 → **Napas 2 menit** (membuka jeda napas).
2. Sudah lewat 15.00 dan air kurang dari 4 gelas → **Minum segelas dulu** (tombolnya langsung menambah satu gelas).
3. Sudah lewat 13.00 dan belum makan siang → **Makan siang dulu, tugasnya bisa menunggu**.
4. Beban Padat → **Peregangan 5 menit** (berisi tiga gerakan dengan teks).
5. Sudah lewat 16.00 dan ada sesi fokus hari ini → **Jalan kaki 10 menit sore ini**.

- [ ] Setiap saran bisa ditutup, dan yang sudah ditutup tidak muncul lagi hari itu.

**F. Jeda napas**

- [ ] Selesai sesi Fokus, muncul tawaran **Jeda napas 2 menit**. Bisa dibuka juga dari kartu saran.
- [ ] Pola napasnya Tarik 4 detik, Tahan 2 detik, Hembuskan 6 detik, diulang 10 kali (2 menit).
- [ ] Uap di cangkir teh membesar saat tarik napas dan mengecil saat menghembuskan. Ada teks fase yang jelas dan getar ringan di setiap pergantian fase.
- [ ] Kalau animasi dikurangi, tidak ada gerakan membesar-mengecil: hanya teks fase dan hitungan detik.
- [ ] Bisa dihentikan kapan saja, tanpa kalimat yang membuat merasa gagal.

**G. Kenalan yang membangun pemandangan**

- [ ] Layar kenalan punya pemandangan di bagian atas (bukan putih polos):
  - Langkah nama: nama yang diketik muncul di langit.
  - Langkah kesibukan: setiap kesibukan yang dipilih menumbuhkan satu elemen.
  - Langkah tipe: pemandangan berubah ke tema yang cocok (terencana ke Matcha, ngalir ke Sakura, mepet ke Midnight).
  - Langkah mood: cuacanya ikut mood yang dipilih.
- [ ] Semua tetap terbaca di huruf 200%, dan tetap jalan kalau animasi dikurangi.

### P1: sebaiknya ada

- **Langkah kaki (Android):** dari sensor penghitung langkah HP, tanpa GPS. Butuh izin Aktivitas fisik, dan baru diminta saat user mengetuk **Hitung langkah**. Pembacaan disimpan setiap aplikasi dibuka. Langkah hari ini = pembacaan sekarang dikurangi pembacaan terakhir kemarin (perkiraan; ditulis begitu di layar). Dipakai juga oleh saran 5.
- **Badan di recap:** halaman recap tambahan berisi rata-rata gelas air, makan teratur, dan tidur.

### P2: nanti

- Health Connect untuk langkah dan tidur yang akurat.
- Pengingat minum yang bisa diatur.
- Saran olahraga yang lebih lengkap, sesuai kebiasaan.

## 6. Ukuran keberhasilan

- **Cepat terlihat (1 sampai 2 minggu):** persentase user yang menyelesaikan kenalan; persentase hari dengan check-in badan; tawaran hari berat yang diterima atau diurungkan; jeda napas yang dimulai dan yang selesai.
- **Lambat terlihat (1 sampai 2 bulan):** retensi D7 dan D30; jumlah hari aktif per minggu.
- Semua ukuran ini butuh analitik, dan Beres belum punya. Lihat pertanyaan terbuka.

## 7. Pertanyaan terbuka

- **Data / produk (tidak memblokir):** analitik apa yang boleh dipakai, dan apakah user perlu persetujuan? Sampai diputuskan, tidak ada data yang dikirim.
- **Legal (memblokir rilis Play Store untuk langkah):** kalimat untuk izin Aktivitas fisik dan entri di kebijakan privasi.
- **Desain (tidak memblokir):** apakah kartu Badan perlu bisa disembunyikan oleh user yang tidak mau mencatatnya?

## 8. Urutan kerja

1. Data dan perhitungan: beban, badan, pola, saran. Semuanya diuji.
2. Hari ini: tingkat beban, tawaran hari berat, kartu badan, kartu saran.
3. Jeda napas di Fokus.
4. Pola kamu di Saya, dan halaman badan di recap.
5. Kenalan dengan pemandangan.
6. Langkah kaki di Android.
