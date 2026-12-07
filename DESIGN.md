---
name: Beres
description: To-do list personal dengan tiga tema (Sakura, Midnight, Matcha; di kode mekar, tangguh, kalem) dan mood harian yang menata ulang seluruh aplikasi, bukan sekadar mengganti aksen.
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
  kalem-bg: "#F2EEE6"
  kalem-surface: "#FBF9F4"
  kalem-ink: "#1C2A21"
  kalem-muted: "#586459"
  kalem-primary: "#3F6B4E"
  kalem-strong: "#23402F"
  kalem-on-strong: "#F4F1EA"
  kalem-accent: "#E6A566"
  kalem-tertiary: "#C9D4C0"
  kalem-line: "#E1DCD0"
  kalem-late: "#8A5A12"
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
    fontFamily: "Gloock, serif"
    fontSize: "2.25rem"
    fontWeight: 400
    lineHeight: 1.06
    letterSpacing: "-0.01em"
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
  kalem: "20px"
  check-mekar: "50%"
  check-tangguh: "3px"
  check-kalem: "50%"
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

<!-- impeccable:design-map -->
Name: Beres
Colors: primary: mekar-primary #E5527A; secondary: mekar-accent #FFC2A1; tertiary: mekar-tertiary #CDB8F0; neutral: mekar-bg #FFF4F3; primary: mekar-strong #CC3762; primary: tangguh-primary #3C8CFF (+27 more in the sidecar)
Fonts: Fraunces (display-mekar); Barlow Condensed (display-tangguh); Gloock (display-kalem); Plus Jakarta Sans (headline, title, body, label)
Spacing: xs 4px, sm 8px, md 12px, lg 16px, xl 22px
Radius: mekar 22px, tangguh 6px, kalem 20px, check-mekar 50%, check-tangguh 3px, check-kalem 50%, pill 999px
North Star: "Satu Aplikasi, Tiga Watak"
Rules:
- The Strong-for-Text Rule. Teks dan isian tombol memakai `*-strong`, bukan `*-primary`.
- The Gentle Late Rule. Tenggat lewat memakai warna `*-late` dengan kalimat yang tidak menghakimi; tidak ada merah alarm.
- The Display-Only Character Rule. Font display tema hanya untuk judul layar, wordmark, judul onboarding, dan angka hitungan.
- The Tabular Numbers Rule. Jam, tanggal, dan angka stepper memakai angka tabular.
- The Flat Card Rule. Kartu, chip, dan baris tidak pernah berbayang; pisahkan dengan tona dan garis 1px.
- The No-Pill-in-Tangguh Rule. Di Tangguh tidak ada bentuk pil; semua tombol, chip, dan segmen memakai sudut tema.
- The Shared Slide Rule. Pilihan (tab bar, kalender, mood, suara latar, segmen) ditandai satu bayangan yang meluncur (`Motion.slide` + `Motion.spring`); warna isi berganti dengan `Motion.fast`; semua durasi lewat `context.motion`.
- The Drawn Scene Rule. Gambar di kartu rencana dilukis kode (`LandscapePainter`), bukan foto; matahari (bulan di Midnight) naik seiring tugas beres.
- The Honest Mood Rule. Mood dicatat per hari (1 berat sampai 5 baik) dengan ikon wajah Material, bukan emoji; pengguna lama tidak diberi mood contoh; wawasan hanya tampil kalau ada pembandingnya.
- The Living Scene Rule. Pemandangan adalah satu hal yang paling diingat. Langit dari luar, matahari dari kamu: kalau user menyalakan cuaca (lokasi perkiraan HP atau kota yang diketik, data Open-Meteo, diambil saat dibuka dan tiap 30 menit), langit ikut cuaca asli (cerah, berawan, kabut, gerimis, hujan, badai dengan kilat), malam (langit ungu/hijau tua, bulan sabit, bintang, teks di atasnya jadi terang), dan musim (kemarau April sampai Oktober: bukit lebih kering; musim hujan: kabut lebih tebal); data lebih dari 3 jam atau cuaca mati membuat langit kembali ikut mood hari itu (1 hujan, 2 gerimis, 3 berawan, 4 cerah dengan burung, 5 bersinar; Midnight memakai bintang jatuh), dan setiap tugas beres menumbuhkan satu elemen tema (pohon sakura, rumah menyala, pagar teh), maksimal sepuluh, di kanan supaya tidak tertutup tombol. Gerakan cuaca berhenti saat animasi dikurangi.
- The Rest Day Rule. Streak menghitung hari dengan tugas beres atau sesi fokus; satu hari bolong per pekan (Senin sampai Minggu) tidak memutus rentetan, dan hari ini yang belum aktif tidak pernah dianggap putus.
- The Spill Not Fail Rule. Membatalkan sesi Fokus menumpahkan teh dengan kalimat yang menenangkan ("Seduh lagi kapan saja"), bukan pesan gagal.
- The Gentle Load Rule. Beban hari (Ringan, Sedang, Padat) selalu tertulis sebagai teks; tawaran geser ke besok hanya muncul di hari Padat dengan mood 1 sampai 2, menyebut nama tugasnya dulu, tidak pernah memindahkan tugas penting, lewat tenggat, atau berulang, dan selalu bisa diurungkan.
- The One Nudge Rule. Paling banyak satu kartu saran di Hari ini, ajakan ringan (bukan saran medis), dan yang ditutup tidak muncul lagi hari itu.
- The Breath Rule. Jeda napas 4-2-6 sepuluh putaran memakai uap teh yang membesar dan mengecil; dengan animasi dikurangi hanya teks fase dan hitungan; berhenti di tengah memakai kalimat yang sama ringannya.
- The Building Scene Rule. Kenalan punya pemandangan di atas: nama muncul di langit, tiap kesibukan menumbuhkan satu elemen, tipe mengganti dunianya, mood mengatur cuaca; mengecil saat keyboard terbuka.
- The Write It Yourself Rule. Kenalan tidak menaruh tugas apa pun dan tidak memberi saran tugas: Hari ini mulai kosong, dengan satu ajakan ("Apa yang mau kamu beresin hari ini?") yang membuka lembar tulis. Satu cara menambah tugas: tombol + di tengah tab bar membuka lembar tulis di bawah (kolom langsung fokus, tombol kirim di kanan dekat jempol); satu baris jadi satu tugas, lembar tetap terbuka dan menampilkan yang baru ditulis. Kalimatnya dibaca seperti ngobrol, di HP tanpa AI (`parseQuick`): tanggal, jam ("jam 8 teng", "besok pagi"), penting/santai, pengingat ("ingetin 30 menit sebelumnya", "jangan lupa"), list (nama list yang disebut, kata lazim Kerja/Rumah, "#rumah"), dan langkah dari "antara lain/yaitu/:" atau kalimat berikutnya yang berupa daftar; kalimat pengantar dibuang, sisanya ke catatan. Tugas lama berjudul kalimat panjang mendapat tombol "Rapikan jadi N langkah" di detail (dengan Urungkan). Detail tugas berupa baris tenang tanpa kartu; langkah (subtask) tersembunyi di balik "Tambah langkah" dan tiap langkah bisa "Jadikan tugas sendiri". Setiap tugas bisa dihapus dengan geser ke kiri (ke kanan untuk beres), selalu dengan Urungkan.
- The One Place Rule. Tiap hal punya satu pintu: Hari ini hanya untuk hari ini (tanggal kecil di atas sapaan; hari lain dilihat di Kalender), Saya hanya dari tab bawah (tanpa avatar di kanan atas), Fokus dari tombol di kartu pemandangan (layar sendiri; saat sesi berjalan tombolnya jadi "Lanjut fokus" dengan sisa waktu). Di pemandangan, di atas Mulai fokus, ada satu baris cuaca dengan huruf isi ("Hujan di Bandung, 24°"), bukan angka besar; mengetuknya membuka pengaturan cuaca (juga di Saya). Kata bijak harian (`sayingFor`) sedang disembunyikan. Mood hanya diisi di Hari ini, tidak di Kalender.
- The Cover Rule. Hari ini dibuka dengan pemandangan sepertiga layar (sampai ke bawah status bar) dengan tanggal, sapaan, kata hari ini, dan Mulai fokus di atasnya. Isi lainnya (Rencana, tugas, mood, badan) ada di lembaran bersudut lengkung yang digulir naik menutupi pemandangan; pemandangan bergerak setengah kecepatan dan muncul lagi saat digulir balik. Gambarnya tidak menangkap sentuhan, jadi geser di mana saja menggulir. Tab bar adalah `bottomNavigationBar`, sehingga snackbar selalu di atasnya.
- The Flask Rule. Air dilihat penuh di layar wadah (dari "Lihat wadah" di kartu Badan): lingkaran datar dengan dinding tipis, tanpa bayangan, satu garis per gelas, air biru yang sedikit diwarnai tema dengan dua lapis ombak; permukaannya tetap datar terhadap bumi jadi ikut miring saat HP dimiringkan (sensor hanya aktif selama layar terbuka). Penuh = target 8 gelas, masih menyisakan ruang di atas supaya permukaan terlihat. Angka gelas memakai font display tema; aksi utama "Tambah segelas" lebar di bawah, "Kurangi segelas" teks kecil. Kurangi gerakan: air diam dan rata, tanpa sensor.
- The Detail Rule. Isi di dalam tugas disebut "detail" (rincian kegiatan atau barang), tombolnya "Tambah detail". Tugas belanja tetap bisa memberi harga per detail.
- The Thumb Rule. Aksi utama layar penuh (Simpan di detail tugas dan Ulangi & ingatkan) adalah tombol lebar di bawah (`BottomAction`, tinggi 54), bukan tombol kecil di kanan atas. Ia duduk di slot bawah Scaffold sehingga snackbar muncul di atasnya dan tombol ikut naik di atas keyboard. Aksi berbahaya (Hapus) tetap teks kecil di akhir isi, jauh dari tombol utama. Perubahan tetap tersimpan sendiri; tanda "Tersimpan" muncul sebentar di atas.
- The Smile Wait Rule. Sesudah pertanyaan kenalan ada jeda singkat (2,6 detik, 1,2 detik kalau gerakan dikurangi) dengan nama user dan senyum yang menutup jadi titik, melompati mata, lalu tersenyum lagi, memakai warna tema hasil kenalan; tanpa logo pihak lain.
- The Local Pattern Rule. Pola dan saran dihitung di HP dari 28 hari terakhir, tanpa server; sebuah pola hanya tampil kalau tiap sisi pembandingnya punya minimal tiga hari. Langkah kaki dari sensor HP, tanpa lokasi, izinnya diminta saat tombolnya diketuk.
Don't:
- Don't membuat satu tampilan default yang hanya diganti warna aksennya.
- Don't memakai font display tema untuk isi, tombol, atau label.
- Don't memakai bentuk pil di Tangguh.
- Don't memakai merah alarm atau kalimat menghakimi untuk task yang lewat tenggat.
- Don't menambah bayangan pada kartu atau elemen aplikasi.
Do:
- Do ganti seluruh paket token saat tema berganti (transisi latar 500ms).
- Do pakai `*-strong` untuk teks dan isian tombol; `*-primary` untuk grafis dan centang.
- Do beri setiap tema tanda tangan progres dan selebrasinya sendiri.
- Do hormati "kurangi gerakan": tanpa transisi, tanpa partikel.
- Do pakai `onStrong` penuh (tanpa transparansi) untuk teks kecil di atas isian `strong`, supaya kontras tetap 4.5:1 di Sakura dan Midnight.
Full: .impeccable/design-full.md (read a section when you need its detail)
