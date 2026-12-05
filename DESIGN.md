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

<!-- impeccable:design-map -->
Name: Beres
Colors: primary: mekar-primary #E5527A; secondary: mekar-accent #FFC2A1; tertiary: mekar-tertiary #CDB8F0; neutral: mekar-bg #FFF4F3; primary: mekar-strong #CC3762; primary: tangguh-primary #3C8CFF (+27 more in the sidecar)
Fonts: Fraunces (display-mekar); Barlow Condensed (display-tangguh); Plus Jakarta Sans (display-kalem, headline, title, body, label)
Spacing: xs 4px, sm 8px, md 12px, lg 16px, xl 22px
Radius: mekar 22px, tangguh 6px, kalem 14px, check-mekar 50%, check-tangguh 3px, check-kalem 8px, pill 999px
North Star: "Satu Aplikasi, Tiga Watak"
Rules:
- The Strong-for-Text Rule. Teks dan isian tombol memakai `*-strong`, bukan `*-primary`.
- The Gentle Late Rule. Tenggat lewat memakai warna `*-late` dengan kalimat yang tidak menghakimi; tidak ada merah alarm.
- The Display-Only Character Rule. Font display tema hanya untuk judul layar, wordmark, judul onboarding, dan angka hitungan.
- The Tabular Numbers Rule. Jam, tanggal, dan angka stepper memakai angka tabular.
- The Flat Card Rule. Kartu, chip, dan baris tidak pernah berbayang; pisahkan dengan tona dan garis 1px.
- The No-Pill-in-Tangguh Rule. Di Tangguh tidak ada bentuk pil; semua tombol, chip, dan segmen memakai sudut tema.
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
Full: .impeccable/design-full.md (read a section when you need its detail)
