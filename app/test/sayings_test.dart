import 'package:beres/theme/sayings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kata bijak: 366 berbeda, berganti tiap hari, berulang tiap tahun', () {
    expect(dailySayings, hasLength(366));
    expect(dailySayings.toSet(), hasLength(366));
    expect(dailySayings.every((s) => s.split('\n').length == 2), isTrue);
    expect(sayingFor(DateTime(2026)), dailySayings.first);
    expect(sayingFor(DateTime(2028, 12, 31)), dailySayings.last); // tahun kabisat
    final year = {for (var d = DateTime(2026); d.year == 2026; d = DateTime(d.year, d.month, d.day + 1)) sayingFor(d)};
    expect(year, hasLength(365));
    expect(sayingFor(DateTime(2027, 3, 4)), sayingFor(DateTime(2026, 3, 4)));
  });
}
