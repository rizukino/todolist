# Beres (nama sementara)

Aplikasi to-do untuk iOS, Android, dan web. Tampilannya menyesuaikan pilihan user sejak layar pertama: tema, gaya bahasa, dan selebrasinya. Target user usia 20–40an.

![Aplikasi Flutter: onboarding (Mekar), Hari Ini (Tangguh), detail dan pengulangan (Kalem)](design/aplikasi-flutter.png)

## Isi repo

| Folder / file | Isi |
|---|---|
| `app/` | Aplikasi Flutter (iOS, Android, web) |
| `supabase/migrations/` | Skema database + aturan keamanan (RLS) |
| `docs/spec-mvp.md` | Spec MVP: fitur, sistem tema, metrik, tahapan |
| `design/layar-utama.html` | Mockup interaktif 4 layar utama dalam 3 tema |
| `PRODUCT.md`, `DESIGN.md` | Ringkasan produk dan sistem desain (versi lengkap: `.impeccable/design-full.md`) |

## Menjalankan aplikasi

Butuh [Flutter](https://docs.flutter.dev/get-started/install) 3.50 atau lebih baru.

```bash
cd app
flutter pub get
flutter run            # pilih perangkat: Chrome, emulator Android, atau simulator iOS
flutter test           # 17 tes logika inti
```

Tanpa Supabase, data disimpan di perangkat (mulai dengan beberapa contoh task).

## Menyambungkan ke Supabase

1. Buat proyek di [supabase.com](https://supabase.com).
2. Jalankan isi `supabase/migrations/20261205000000_init.sql` di SQL Editor.
3. Di **Authentication → Sign In / Providers**, nyalakan **Anonymous sign-ins** (sementara, sampai login Google/Apple/email dibuat).
4. Jalankan aplikasi dengan URL dan publishable key proyekmu (Project Settings → API Keys):

```bash
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
```

APK Android (arm64, sekitar 19 MB):

```bash
flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
```

## Status

| Bagian | Status |
|---|---|
| 4 layar utama (onboarding, Hari Ini, detail, pengulangan) + Mendatang dan List | Selesai |
| 3 tema + selebrasi (glitter, percikan las, daun) | Selesai |
| Pengulangan, pengingat (teks dan jadwal), urutan Hari Ini, undo hapus | Selesai, dites |
| Simpan ke Supabase + RLS | Selesai, dites di proyek Supabase asli (user lain tidak bisa melihat atau mengubah data) |
| Login Google / Apple / email, hapus akun | Belum |
| Notifikasi lokal untuk pengingat | Belum (jadwalnya sudah dihitung: `Task.reminderTimes()`) |
| Mode offline + sync | Sebagian: kalau tidak bisa tersambung saat dibuka, aplikasi memakai data di perangkat. Sync dua arah belum |
| Ganti tema dari Pengaturan | Belum (sekarang lewat onboarding) |
