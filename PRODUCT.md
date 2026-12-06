# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

<!-- Aplikasi dibangun dengan Flutter untuk iOS, Android, dan web, dengan satu bahasa desain khas Beres di semua perangkat (keputusan user). Konvensi native per OS tidak diikuti, kecuali gesture kembali dan haptic. Mockup desain dibuat dalam HTML. -->

## Stack

Flutter (iOS, Android, web) + Supabase (auth, Postgres dengan RLS, sync). Mockup desain: HTML statis di `design/`.

## Users

Orang Indonesia usia 20–40an yang mengatur sendiri urusan kerja, rumah, dan keluarga. Contohnya mahasiswa tingkat akhir, pekerja awal, pekerja mapan, dan orang tua. Mereka terutama pakai HP, dan membuka web di laptop waktu kerja.

## Product Purpose

To-do list yang terasa personal sejak menit pertama, dan isinya lebih dari sekadar centang: subtask, tenggat + jam, pengingat, pengulangan, prioritas, dan list. Beres juga mencatat mood harian, supaya user bisa melihat hari-harinya, bukan cuma daftar tugasnya: mood tampil di baris minggu, Kalender, dan ringkasan Saya. Hari itu juga tergambar: cuaca pemandangan ikut mood, dan setiap tugas beres menumbuhkan sesuatu di sana. Kebiasaan bertahan dijaga tanpa menghukum: streak dengan satu hari libur per minggu, combo saat menyelesaikan beruntun, recap mingguan yang bisa disimpan jadi gambar, dan widget layar utama Android. Beres juga jadi teman harian: ia membaca seberapa padat harimu dan menawarkan menggeser tugas ringan ke besok saat hari berat, mencatat makan, minum, tidur, dan langkah dengan satu ketukan, memberi satu saran kecil (napas 2 menit, minum, makan siang, peregangan, jalan), dan menunjukkan pola dari datamu sendiri. Semua dihitung di HP; tanpa GPS dan tanpa hitung kalori (lihat `docs/spec-wellness.md`). Sukses berarti user bertahan: aktivasi hari pertama ≥ 50%, retensi D7 ≥ 25% (lihat `docs/spec-mvp.md`).

## Positioning

Onboarding adalah kenalan singkat tanpa login (login anonim jalan di belakang): nama, kesibukan (maks. tiga, membentuk pemandangan; tidak menambah tugas atau saran, Hari ini mulai kosong dan user menulis tugasnya sendiri di kolom bawah), tipe user, dan mood hari ini. Tema lalu dipilihkan sebagai hasilnya: terencana ke Matcha (hijau teh dan krem), ngalir ke Sakura (pink), gas kalau mepet ke Midnight (biru malam dengan aksen oranye), dan bisa digeser ke tema lain sebelum masuk. Tidak ada pertanyaan gender. Tema bisa diganti kapan saja, dan mengubah warna, huruf, bentuk, gambar progres, dan selebrasi, bukan cuma warna aksen. Gaya bahasa (Hangat, Lugas, Tenang) awalnya ikut tema yang dipilih, lalu bisa diganti sendiri di Saya tanpa mengubah tema. Di kode dan DESIGN.md, ketiga tema masih bernama mekar, tangguh, dan kalem.

## Operating Context

Dipakai sekilas berkali-kali sehari di HP: cek Hari Ini di pagi hari, tambah task cepat saat ide muncul, centang saat selesai. Urusan rutin (tagihan, laporan, jadwal anak) sangat dominan, jadi pengulangan dan pengingat adalah fitur inti.

## Capabilities and Constraints

- MVP: lihat `docs/spec-mvp.md` (P0, P1, P2).
- Mobile harus bisa offline. Pengingat dijadwalkan sebagai notifikasi lokal.
- Wajib Sign in with Apple (karena ada login Google) dan hapus akun dari dalam aplikasi.
- Aplikasi tidak menanyakan atau menyimpan gender.
- Belum diputuskan: nama final ("Beres" masih nama sementara), dukungan bahasa Inggris, dan monetisasi.

## Brand Commitments

- Nama kerja: Beres.
- Tiga tema: Sakura, Midnight, Matcha (di kode: mekar, tangguh, kalem). Arah visualnya sudah disetujui di `design/tema-hari-ini.html`.
- Bahasa Indonesia yang akrab tapi dewasa. Gaya bahasa Hangat, Lugas, dan Tenang ada di spec bagian 7 (ditulis per tema padanannya: Mekar, Tangguh, Kalem).
- Task yang lewat tenggat tidak pernah "dimarahi".

## Evidence on Hand

Belum ada data pengguna, testimoni, atau angka nyata. Semua isi task di mockup adalah contoh buatan.

## Product Principles

1. Personal sejak layar pertama: tema terasa sejak onboarding, bukan di menu pengaturan.
2. Cepat dicatat, jelas dibaca: menambah task harus secepat menulis catatan.
3. Rutinitas diurus aplikasi: yang berulang tidak perlu diketik ulang.
4. Menyemangati, tidak menghakimi.

## Accessibility & Inclusion

- Ketiga tema sama derajatnya; tidak ada tema yang dianggap bawaan untuk jenis kelamin tertentu.
- Tulisan tetap terbaca saat ukuran font sistem diperbesar sampai 200%.
- Kontras teks minimal 4.5:1.
- Animasi mengikuti setelan "kurangi gerakan".
