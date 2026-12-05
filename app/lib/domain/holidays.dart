/// Libur nasional (L) dan cuti bersama (C) Indonesia.
/// 2026: SKB 3 Menteri 2025. 2027: SKB 3 Menteri 15 September 2026 (setneg.go.id),
/// ditambah tanggal tetap dan hari raya Kristen yang dihitung dari Paskah.
const _raw = {
  '2026-12-24': 'C Cuti bersama Natal',
  '2026-12-25': 'L Natal',
  '2027-01-01': 'L Tahun Baru 2027',
  '2027-01-05': 'L Isra Mikraj',
  '2027-02-06': 'L Tahun Baru Imlek',
  '2027-03-08': 'L Hari Suci Nyepi',
  '2027-03-09': 'C Cuti bersama Idulfitri',
  '2027-03-10': 'L Idulfitri',
  '2027-03-11': 'L Idulfitri',
  '2027-03-12': 'C Cuti bersama Idulfitri',
  '2027-03-26': 'L Wafat Yesus Kristus',
  '2027-03-28': 'L Paskah',
  '2027-05-01': 'L Hari Buruh',
  '2027-05-06': 'L Kenaikan Yesus Kristus',
  '2027-05-18': 'C Cuti bersama Iduladha',
  '2027-05-19': 'C Cuti bersama Waisak',
  '2027-05-20': 'L Hari Raya Waisak',
  '2027-06-01': 'L Hari Lahir Pancasila',
  '2027-08-17': 'L Hari Kemerdekaan',
  '2027-12-24': 'C Cuti bersama Natal',
  '2027-12-25': 'L Natal',
  '2027-12-26': 'L Isra Mikraj',
};

/// (nama, cutiBersama) untuk tanggal itu, atau null.
(String, bool)? holidayOn(DateTime d) {
  final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  final v = _raw[key];
  return v == null ? null : (v.substring(2), v.startsWith('C'));
}
