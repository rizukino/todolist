---
version: 1
slug: "design-layar-utama-html"
primary_target: "design/layar-utama.html"
related_targets: []
---

Scope: empat layar inti aplikasi (onboarding pilih gender + pratinjau tema, Hari Ini, detail task, atur pengulangan & pengingat) dalam tiga tema. Mode: Operate. Build code-led.

## Direction contract

THESIS: Pilihan di layar pertama menata ulang seluruh aplikasi. Saat user memilih di onboarding, keempat layar langsung berganti tema. Tidak ada satu "tampilan default" yang diberi warna lain lewat pengaturan.

OWN-WORLD: Mengikuti `design/tema-hari-ini.html`. Mekar: jambu, plum, persik, lilac; Fraunces lembut; sudut 22; kelopak. Tangguh: navy malam, biru listrik, oranye; Barlow Condensed; sudut 6; bar misi. Kalem: embun, sage, matahari; Plus Jakarta Sans; sudut 14; busur matahari. Isi selalu memakai Plus Jakarta Sans. Ikon SVG dengan garis 1.75.

STORY: User melihat temanya langsung hidup, paham apa yang harus beres hari ini, bisa membuka satu task dan melihat semua detailnya, lalu mengatur pengulangan dalam satu kalimat yang bisa dibaca ("Tiap bulan tanggal 5, jam 10.00").

FIRST VIEWPORT: Pemilih tema di bagian atas halaman. Di bawahnya empat ponsel berjajar dengan urutan alur: onboarding, Hari Ini, detail, pengulangan. Aksi utama ada di onboarding: memilih gender, yang mengganti tema keempat ponsel.

FORM: Mockup interaktif empat ponsel, posisi 1 dari daftar. seed: none (pinned), "Desain 4 layar utama: (1) onboarding pilih gender + pratinjau tema, (2) Hari Ini, (3) detail task, (4) atur pengulangan & pengingat" dan "Semuanya (Recommended)" (dunia visual mockup Hari Ini dipertahankan).

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
