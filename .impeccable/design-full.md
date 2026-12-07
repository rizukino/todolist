---
name: Beres
description: To-do list personal dengan tiga tema (Mekar, Tangguh, Kalem) yang menata ulang seluruh aplikasi, bukan sekadar mengganti aksen.
colors:
  mekar-bg: "#FFF4F3"
  mekar-surface: "#FFFFFF"
  mekar-ink: "#4A1F3D"
  mekar-muted: "#86637A"
  mekar-primary: "#E5527A"
  mekar-strong: "#CC3762"
  mekar-on-strong: "#FFFFFF"
  mekar-accent: "#FFC2A1"
  mekar-tertiary: "#CDB8F0"
  mekar-line: "#F6DDE3"
  mekar-late: "#CC3762"
  tangguh-bg: "#0E1729"
  tangguh-surface: "#17233B"
  tangguh-ink: "#EAF0F8"
  tangguh-muted: "#9AA9C2"
  tangguh-primary: "#3C8CFF"
  tangguh-strong: "#3C8CFF"
  tangguh-on-strong: "#0E1729"
  tangguh-accent: "#FF7A1A"
  tangguh-tertiary: "#7FD1C7"
  tangguh-line: "#26344F"
  tangguh-late: "#FF7A1A"
  kalem-bg: "#ECEFE8"
  kalem-surface: "#F9F9F5"
  kalem-ink: "#22302A"
  kalem-muted: "#5C6B61"
  kalem-primary: "#5E8066"
  kalem-strong: "#567A5E"
  kalem-on-strong: "#FFFFFF"
  kalem-accent: "#E3A93E"
  kalem-tertiary: "#C9B89A"
  kalem-line: "#DAE0D4"
  kalem-late: "#8A5F0E"
typography:
  display-mekar:
    fontFamily: "Fraunces, serif"
    fontSize: "2.3rem"
    fontWeight: 600
    lineHeight: 1
    letterSpacing: "-0.01em"
    fontVariation: "'SOFT' 100, 'WONK' 1"
  display-tangguh:
    fontFamily: "Barlow Condensed, sans-serif"
    fontSize: "2.75rem"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "-0.01em"
  display-kalem:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "2.1rem"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "-0.03em"
  headline:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "1.3rem"
    fontWeight: 700
    lineHeight: 1.25
  title:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "0.9rem"
    fontWeight: 600
    lineHeight: 1.3
  body:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "0.86rem"
    fontWeight: 500
    lineHeight: 1.5
  label:
    fontFamily: "Plus Jakarta Sans, sans-serif"
    fontSize: "0.74rem"
    fontWeight: 600
    lineHeight: 1.4
rounded:
  mekar: "22px"
  tangguh: "6px"
  kalem: "14px"
  check-mekar: "50%"
  check-tangguh: "3px"
  check-kalem: "8px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "22px"
components:
  button-primary-mekar:
    backgroundColor: "{colors.mekar-strong}"
    textColor: "{colors.mekar-on-strong}"
    rounded: "{rounded.pill}"
    padding: "14px"
  button-primary-tangguh:
    backgroundColor: "{colors.tangguh-strong}"
    textColor: "{colors.tangguh-on-strong}"
    rounded: "{rounded.tangguh}"
    padding: "14px"
  button-primary-kalem:
    backgroundColor: "{colors.kalem-strong}"
    textColor: "{colors.kalem-on-strong}"
    rounded: "{rounded.pill}"
    padding: "14px"
  card-mekar:
    backgroundColor: "{colors.mekar-surface}"
    rounded: "{rounded.mekar}"
  card-tangguh:
    backgroundColor: "{colors.tangguh-surface}"
    rounded: "{rounded.tangguh}"
  card-kalem:
    backgroundColor: "{colors.kalem-surface}"
    rounded: "{rounded.kalem}"
  checkbox-mekar:
    rounded: "{rounded.check-mekar}"
    size: "24px"
  checkbox-tangguh:
    rounded: "{rounded.check-tangguh}"
    size: "24px"
  checkbox-kalem:
    rounded: "{rounded.check-kalem}"
    size: "24px"
---

# Design System: Beres

## Overview

**Creative North Star: "Satu Aplikasi, Tiga Watak"**

Beres punya satu struktur UI dan tiga paket token. Mekar (lembut, jambu dan plum), Tangguh (gelap, navy malam dengan biru listrik dan oranye), dan Kalem (netral, embun dan sage). Tema bukan warna aksen yang ditukar: setiap tema membawa huruf display, sudut, bentuk kotak centang, gambar progres, dan selebrasinya sendiri. Tata letak, urutan, dan isi tetap sama di ketiganya.

Kepadatannya rendah dan ramah jempol: kartu datar di atas latar bertonasi, garis 1px, ikon SVG bergaris. Isi selalu Plus Jakarta Sans; watak tema muncul di judul, bentuk, dan gerak. Token dicatat netral platform (1rem = 16 logical px/dp) agar bisa dipetakan langsung ke `ThemeExtension` Flutter.

**Key Characteristics:**
- Tiga paket token, satu UI; ganti tema mengganti semua token sekaligus.
- Display per tema, isi selalu Plus Jakarta Sans.
- Datar: kedalaman dari pergantian tona latar ke permukaan, bukan bayangan.
- Tanda tangan progres dan selebrasi berbeda per tema.

## Colors

Setiap tema memakai peran yang sama: latar, permukaan, tinta, redup, utama, kuat, aksen, tersier, garis, terlambat.

### Primary
- **Jambu Mekar / Biru Listrik / Sage Kalem** (`*-primary`): kotak centang, kelopak/segmen/busur yang terisi, garis pilihan aktif, titik list Kerja.
- **Jambu Tua / Biru Listrik / Sage Tua** (`*-strong`): isian tombol utama, chip/hari/segmen terpilih, tombol teks, wordmark. Selalu dipasangkan dengan `*-on-strong`.

### Secondary
- **Persik / Oranye Las / Kuning Matahari** (`*-accent`): inti bunga, matahari di busur, bar misi penuh, cincin fokus, titik list Rumah.

### Tertiary
- **Lilac / Toska / Pasir** (`*-tertiary`): titik list Keluarga dan swatch ketiga di pemilih tema.

### Neutral
- **Latar** (`*-bg`) layar; **Permukaan** (`*-surface`) kartu, tab bar, chip; **Tinta** (`*-ink`) teks utama; **Redup** (`*-muted`) meta, tanggal, label; **Garis** (`*-line`) border, pemisah, trek progres kosong.
- **Terlambat** (`*-late`): teks tenggat lewat dan bendera prioritas. Mekar memakai jambu tua, Tangguh oranye, Kalem cokelat madu, tidak pernah merah peringatan.

### Named Rules
**The Strong-for-Text Rule.** Teks dan isian tombol memakai `*-strong`, bukan `*-primary`. Di Mekar dan Kalem, `*-primary` hanya untuk grafis (kontras 3.35 dan 3.8 di latar). Semua pasangan teks yang terkirim lolos 4.5:1.

**The Gentle Late Rule.** Tenggat lewat memakai warna `*-late` dengan kalimat yang tidak menghakimi; tidak ada merah alarm.

## Typography

**Display Font:** Fraunces (Mekar, sumbu SOFT 100 dan WONK 1), Barlow Condensed (Tangguh), Plus Jakarta Sans (Kalem)
**Body Font:** Plus Jakarta Sans (fallback system-ui, sans-serif), bobot 400 sampai 800

**Character:** Display memberi watak: Fraunces bulat dan hangat, Barlow Condensed rapat dan tegas, Jakarta rapat dan tenang. Isi tetap satu suara.

### Hierarchy
- **Display** (per tema, lihat token): judul layar "Hari ini" / "Misi hari ini" dan wordmark. Judul onboarding 1.75rem (Tangguh 2.1rem), line-height 1.1.
- **Count** (display tema, 700, 2.4rem, line-height 0.9): angka misi tuntas di Tangguh.
- **Headline** (700, 1.3rem, 1.25): judul task di layar detail.
- **Title** (600, 0.9rem, 1.3): judul task di daftar; 500 dan dicoret saat selesai.
- **Body** (500, 0.86rem, 1.5): baris properti, langkah, catatan.
- **Label** (600, 0.74rem sampai 0.82rem): meta task, tab, judul bagian, petunjuk.

### Named Rules
**The Display-Only Character Rule.** Font display tema hanya untuk judul layar, wordmark, judul onboarding, dan angka hitungan. Isi, tombol, dan label selalu Plus Jakarta Sans.

**The Tabular Numbers Rule.** Jam, tanggal, dan angka stepper memakai angka tabular.

## Layout

Satu kolom di ponsel. Konten bergulir dengan padding 22px atas dan 16px sisi, jarak antarblok 14px, antartask 7px. Kartu berisi 11 sampai 14px. Struktur tetap: bar atas (kembali, judul, aksi teks), area gulir, kolom tambah cepat, lalu tab bar dengan garis atas 1px di permukaan. Target sentuh minimal 40px (tombol ikon), 34px di stepper.

## Elevation & Depth

Datar. Kedalaman datang dari tona: latar `*-bg`, kartu `*-surface`, dipisah garis 1px `*-line`. Tidak ada bayangan pada elemen aplikasi.

### Named Rules
**The Flat Card Rule.** Kartu, chip, dan baris tidak pernah berbayang; pisahkan dengan tona dan garis 1px.

## Shapes

Sudut adalah watak. Mekar 22px dan kotak centang bulat penuh; Tangguh 6px dan kotak centang 3px; Kalem 14px dan kotak centang 8px. Task di daftar memakai 0.7x sudut tema. Tombol utama, chip, segmen, dan kolom tambah berbentuk pil di Mekar dan Kalem, tapi mengikuti 6px di Tangguh. Pemilih hari bulat di Mekar, mengikuti sudut centang di yang lain. Ikon SVG 20px, garis 1.75, ujung membulat.

### Named Rules
**The No-Pill-in-Tangguh Rule.** Di Tangguh tidak ada bentuk pil; semua tombol, chip, dan segmen memakai sudut tema.

## Components

### Buttons
- **Utama:** lebar penuh, padding 14px, `*-strong` dengan `*-on-strong`, 700, ikon opsional dengan jarak 8px.
- **Teks:** 700, warna `*-strong` (Tangguh `*-primary`), padding 8px 10px.
- **Ikon:** 40px, latar `*-line` saat hover.
- **Fokus:** garis 3px `*-accent`, offset 2px, di semua elemen interaktif.

### Chips / Segmen
- **Gaya:** permukaan, garis 1px, 600 0.8rem. Terpilih: `*-strong` dengan `*-on-strong`. Segmen berada dalam wadah ber-padding 3px.

### Cards / Containers
- **Sudut:** `{rounded.<tema>}`; **Latar:** `*-surface`; **Border:** 1px `*-line`; tanpa bayangan.

### Kotak Centang
24px (20px untuk subtask), garis 2px `*-primary`, sudut per tema. Saat dicentang terisi `*-primary` dengan centang `*-on-strong`; ditekan menyusut ke 0.9 dalam 150ms. Opsi radio memakai lingkaran 20px.

### Navigation
Tab bar di permukaan, label 0.76rem 600. Tab aktif berwarna tinta dengan penanda per tema: Mekar pil `*-line`, Tangguh garis bawah 3px `*-primary`, Kalem titik 5px `*-primary` di bawah.

### Tanda Tangan Progres
- **Mekar, bunga:** satu kelopak per task di sekitar inti `*-accent`; kelopak selesai `*-primary`, sisanya `*-line`.
- **Tangguh, bar misi:** angka hitungan besar plus bar bersegmen (segmen 10px, jarak 4px). Saat semua tuntas, seluruh bar berubah `*-accent`.
- **Kalem, busur matahari:** busur setengah lingkaran 3px; terisi `*-primary` sesuai proporsi, matahari `*-accent` bergerak di ujungnya.

### Selebrasi
Dipicu saat task dicentang; versi besar saat semua beres. Dimatikan penuh bila "kurangi gerakan" aktif.
- **Mekar:** bintang glitter berkelip (jambu, persik, lilac, kuning, putih); semua beres menambah hujan glitter.
- **Tangguh:** percikan las oranye ke kuning pucat yang jatuh cepat, plus cincin kejut biru yang melebar.
- **Kalem:** daun sage dan kuning madu melayang pelan; semua beres menambah daun turun dari atas.

## Do's and Don'ts

### Do:
- **Do** ganti seluruh paket token saat tema berganti (transisi latar 500ms).
- **Do** pakai `*-strong` untuk teks dan isian tombol; `*-primary` untuk grafis dan centang.
- **Do** beri setiap tema tanda tangan progres dan selebrasinya sendiri.
- **Do** hormati "kurangi gerakan": tanpa transisi, tanpa partikel.

### Don't:
- **Don't** membuat satu tampilan default yang hanya diganti warna aksennya.
- **Don't** memakai font display tema untuk isi, tombol, atau label.
- **Don't** memakai bentuk pil di Tangguh.
- **Don't** memakai merah alarm atau kalimat menghakimi untuk task yang lewat tenggat.
- **Don't** menambah bayangan pada kartu atau elemen aplikasi.

## Tampilan Hari ini (versi mood)

Urutan dari atas: sapaan dengan font display + avatar inisial (wajah mood hari ini di sudut, membuka Saya); baris minggu Sen–Min (bayangan `strong` meluncur, titik tugas atau wajah mood di bawah angka, panah dan geser untuk pindah minggu, tombol "Hari ini" kalau sedang melihat hari lain); kartu rencana (pemandangan dilukis kode, kalimat `BeresCopy.hero`, tombol "Mulai fokus" ke tab Fokus, judul rencana, persen, bar; Midnight memakai bar per ruas); tugas sebagai garis waktu (lingkaran centang tersambung garis `line`, jam tabular di kanan); kartu mood berisi `strong` dengan lima wajah dan lingkaran `onStrong` yang meluncur; kutipan harian dari `BeresCopy.quotes` di latar `tertiary` tipis. Tambah cepat di tab ini masuk ke tanggal yang dipilih di baris minggu.

Pemandangan per tema: Sakura langit persik dengan bukit merah muda dan kelopak; Midnight langit malam berbintang, bulan sabit, garis cahaya oranye di cakrawala; Matcha langit krem, bukit hijau berlapis dengan kabut dan baris kebun teh.

## Fokus

Cincin 260 px dengan waktu (font display), status, dan tombol bulat besar mulai/jeda di tengah (satu-satunya tombol mulai). Selama sesi muncul tombol lebar "Selesai sesi (N menit)" yang mencatat menit yang sudah jalan, dan "Batalkan tanpa mencatat". Pilihan suara latar (Hening, Hujan, Hutan, Ombak, Kafe) memakai bayangan meluncur; audionya belum ada dan layar mengatakannya terus terang.

## Mood

Disimpan di `moods_v1` sebagai peta tanggal ke nilai 1–5. Tampil di baris minggu, kartu mood Hari ini, Kalender (baris lima wajah untuk hari terpilih yang tidak di masa depan), dan kartu "Mood 7 hari" di Saya yang membandingkan rata-rata tugas beres di hari ber-mood baik dengan hari lain.

## Onboarding (kenalan dulu, tema belakangan)

Empat pertanyaan di kanvas netral yang bukan milik tema mana pun: latar #FFFFFF, tinta #1F2326, garis #DADDE1, abu #5D6369. Pertanyaan Plus Jakarta Sans tebal 34 px, rata kiri, satu kalimat penjelas di bawahnya; empat ruas progres di atas, "Lewati" di kanan atas, tombol tinta lebar di bawah yang labelnya berubah sesuai keadaan ("Lanjut tanpa nama", "Lewati dulu", "Lihat hasilnya").

- Kesibukan: stiker bergaris tinta 2 px; saat dipilih terisi pasangan `strong`/`onStrong` salah satu tema (bergiliran Sakura, Midnight, Matcha), miring 2–4 derajat, dan meletup dengan `Motion.spring`. Maksimal tiga; sisanya meredup.
- Tipe: tiga baris besar dengan bayangan tinta yang meluncur (aturan efek slide).
- Mood: lima wajah dengan lingkaran tinta yang meluncur.
- Hasil: satu-satunya momen "wah". Layar berpindah ke tema yang disarankan, nama tema tampil besar dengan huruf display tema itu, pemandangan `LandscapePainter` tampil di PageView dengan matahari (bulan di Midnight) terbit, dan `Segmented` tiga tema untuk berpindah. Gaya bahasa tetap mengikuti tipe, tema hanya mengubah tampilan.


## Pemandangan hidup, combo, dan streak

- `LivingScene` (lib/ui/today.dart) membungkus `LandscapePainter` dengan `mood`, `grown` (jumlah tugas beres, beranimasi saat bertambah dengan `Curves.easeOutBack`), dan `t` (putaran 24 detik untuk awan, hujan, burung, sinar). Pemandangan dipotong ke kotaknya sendiri.
- Geser baris ke kanan (lib/ui/swipe.dart): ambang `min(140, lebar × 0,38)`, getar `selectionClick` saat melewati ambang, `mediumImpact` saat dilepas. Latar yang terbuka memakai `strong` dengan ikon centang; baris yang sudah beres memakai `line` dengan ikon batal.
- Combo (lib/ui/celebration.dart): centang dalam 45 detik dari centang sebelumnya menambah hitungan. Mulai 2 muncul tanda di kanan baris dengan font display tema di atas `strong`; mulai 3 ada getar sedang dan letupan kedua. Teks: Sakura "3 beruntun!", Midnight "Combo x3", Matcha "3 berturut-turut".
- Streak (lib/ui/streak_ui.dart): chip di bawah sapaan, terisi `strong` kalau hari ini sudah aktif, bergaris kalau belum ("N hari, lanjutkan hari ini"). Kartu di Saya: angka display, 14 titik hari (aktif, libur dengan ikon bulan, kosong), dan aturan hari libur.

## Fokus: cangkir teh

- `TeaCup` (lib/ui/tea.dart) menggantikan cincin. Isi mulai dari dasar tipis (6%) lalu naik mengikuti progres; uap naik selama sesi berjalan. Warna seduhan: Sakura teh sakura, Midnight teh hitam, Matcha matcha.
- Batal tanpa mencatat memutar animasi tumpah 1,6 detik: miring, mengalir, menggenang di tatakan, lalu tegak lagi.
- Rak seduhan di Saya: satu cangkir per sesi 7 hari terakhir, ukurannya ikut lama sesi (di bawah 20, di bawah 40, 40 menit ke atas).

## Recap mingguan

- Story lima halaman (lib/ui/recap.dart): sampul dengan pemandangan, tugas beres (latar `strong`), cuaca hati, cangkir teh, dan penutup dengan kartu yang bisa disimpan jadi gambar. Maju otomatis tiap 6 detik kecuali animasi dikurangi; ketuk kiri atau kanan, tahan untuk jeda, tombol panah dan Esc di keyboard.
- Simpan gambar: Android ke Galeri (Pictures/Beres) lalu bisa dibagikan; web sebagai unduhan PNG.

## Ketik bebas

- Kolom tambah cepat menandai bagian yang dikenali (tanggal, jam, ulangi, #list, !) langsung di teks dengan warna `strong` tebal dan latar tipis; chip pratinjau berisi ikon dan teks di atas `strong`. Petunjuk kolom bergantian menampilkan contoh kalimat.

## Widget layar utama Android

- `BeresWidget` (Kotlin, RemoteViews): pemandangan hari ini yang digambar aplikasi (PNG 960×360, sudut atas membulat sesuai tema), lalu judul ("2 dari 5 beres, 3 lagi") dan sampai tiga tugas berikut jamnya. Diperbarui setiap data berubah, ditunda 800 ms. Pratinjaunya ada di Saya.

- The Gentle Load Rule. Beban hari (Ringan, Sedang, Padat) selalu tertulis sebagai teks; tawaran geser ke besok hanya muncul di hari Padat dengan mood 1 sampai 2, menyebut nama tugasnya dulu, tidak pernah memindahkan tugas penting, lewat tenggat, atau berulang, dan selalu bisa diurungkan.
- The One Nudge Rule. Paling banyak satu kartu saran di Hari ini, ajakan ringan (bukan saran medis), dan yang ditutup tidak muncul lagi hari itu.
- The Breath Rule. Jeda napas 4-2-6 sepuluh putaran memakai uap teh yang membesar dan mengecil; dengan animasi dikurangi hanya teks fase dan hitungan; berhenti di tengah memakai kalimat yang sama ringannya.
- The Building Scene Rule. Kenalan punya pemandangan di atas: nama muncul di langit, tiap kesibukan menumbuhkan satu elemen, tipe mengganti dunianya, mood mengatur cuaca; mengecil saat keyboard terbuka.
- The Write It Yourself Rule. Kenalan tidak menaruh tugas apa pun dan tidak memberi saran tugas: Hari ini mulai kosong, dengan satu ajakan ("Apa yang mau kamu beresin hari ini?") yang membuka lembar tulis. Satu cara menambah tugas: tombol + di tengah tab bar membuka lembar tulis di bawah (kolom langsung fokus, tombol kirim di kanan dekat jempol); satu baris jadi satu tugas, lembar tetap terbuka dan menampilkan yang baru ditulis. Kalimatnya dibaca seperti ngobrol, di HP tanpa AI (`parseQuick`): tanggal, jam ("jam 8 teng", "besok pagi"), penting/santai, pengingat ("ingetin 30 menit sebelumnya", "jangan lupa"), list (nama list yang disebut, kata lazim Kerja/Rumah, "#rumah"), dan langkah dari "antara lain/yaitu/:" atau kalimat berikutnya yang berupa daftar; kalimat pengantar dibuang, sisanya ke catatan. Tugas lama berjudul kalimat panjang mendapat tombol "Rapikan jadi N langkah" di detail (dengan Urungkan). Detail tugas berupa baris tenang tanpa kartu; langkah (subtask) tersembunyi di balik "Tambah langkah" dan tiap langkah bisa "Jadikan tugas sendiri". Setiap tugas bisa dihapus dengan geser ke kiri (ke kanan untuk beres), selalu dengan Urungkan.
- The One Place Rule. Tiap hal punya satu pintu: Hari ini hanya untuk hari ini (tanggal kecil di atas sapaan; hari lain dilihat di Kalender), Saya hanya dari tab bawah (tanpa avatar di kanan atas), Fokus dari tombol di kartu pemandangan (layar sendiri; saat sesi berjalan tombolnya jadi "Lanjut fokus" dengan sisa waktu). Kalimat besar di kartu pemandangan adalah kata bijak singkat yang berganti tiap hari selama setahun (`sayingFor`, 366 kalimat dua baris); tidak ada kartu kutipan terpisah.
- The Thumb Rule. Aksi utama layar penuh (Simpan di detail tugas dan Ulangi & ingatkan) adalah tombol lebar di bawah (`BottomAction`, tinggi 54), bukan tombol kecil di kanan atas. Ia duduk di slot bawah Scaffold sehingga snackbar muncul di atasnya dan tombol ikut naik di atas keyboard. Aksi berbahaya (Hapus) tetap teks kecil di akhir isi, jauh dari tombol utama. Perubahan tetap tersimpan sendiri; tanda "Tersimpan" muncul sebentar di atas.
- The Smile Wait Rule. Sesudah pertanyaan kenalan ada jeda singkat (2,6 detik, 1,2 detik kalau gerakan dikurangi) dengan nama user dan senyum yang menutup jadi titik, melompati mata, lalu tersenyum lagi, memakai warna tema hasil kenalan; tanpa logo pihak lain.
- The Local Pattern Rule. Pola dan saran dihitung di HP dari 28 hari terakhir, tanpa server; sebuah pola hanya tampil kalau tiap sisi pembandingnya punya minimal tiga hari. Langkah kaki dari sensor HP, tanpa lokasi, izinnya diminta saat tombolnya diketuk.
