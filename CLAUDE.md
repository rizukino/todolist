# CLAUDE.md

Beres: aplikasi to-do (Flutter, Android/iOS/web) dengan tema Sakura, Midnight, dan Matcha (di kode: `mekar`, `tangguh`, `kalem`). Lihat README.md, PRODUCT.md, dan DESIGN.md.

## Efek slide (disetujui pemilik, pakai ini setiap kali diminta)

Kalau diminta "efek slide" pada tombol, tab, atau tanggalan, maksudnya:

- **Satu bayangan bersama** (pil/lingkaran) di belakang pilihan aktif, yang **meluncur** dari pilihan lama ke yang dipencet. Jangan tiap tombol menyala sendiri-sendiri.
- Gerak pegas Ritme HR: `Motion.slide` (450 ms) dengan `Motion.spring` (`Cubic(0.32, 1.32, 0.5, 1)`, ada sedikit pantulan). Keduanya ada di `app/lib/theme/beres_theme.dart`.
- Ikon/teks di atas bayangan berganti warna halus (`Motion.fast`), bukan langsung.
- Polanya: `LayoutBuilder` + `Stack` dengan `AnimatedPositioned` sebagai bayangan di bawah isi yang bisa dipencet.
- Durasi gerak dibungkus `context.motion(...)`, supaya langsung berpindah tanpa geser kalau user menyalakan "kurangi gerakan".

Contoh yang sudah jadi:

- Tab bar bawah: `_TabBar` di `app/lib/ui/home_screen.dart` (bayangan memudar saat tombol Fokus di tengah aktif). Halaman antartab juga bergeser kiri/kanan.
- Tanggal kalender: `CalendarView` di `app/lib/ui/tabs.dart` (lingkaran tanggal terpilih meluncur).
- Segmen pilihan (Prioritas, Tema, 15/25/50 menit): `Segmented` di `app/lib/ui/widgets.dart`.

## Tema dan gaya bahasa

Tidak ada pilihan gender. Gaya bahasa (`BeresCopy`: Hangat, Lugas, Tenang) disimpan sendiri di `store.voice` (kunci simpan `gender`, nama lama) dan dibaca lewat `BeresTokens.voice`, bukan dari tema. Tema hanya mengubah warna, huruf, bentuk, gambar progres, dan selebrasi. Teks yang dibangun dari `BeresCopy` harus tetap utuh di tampilan tema mana pun.

## Setiap perubahan harus terlihat di sidebar

Versi web di artifact "Beres" ikut diperbarui setiap kali aplikasi berubah, dan diuji juga dengan data lama yang sudah tersimpan di browser.
