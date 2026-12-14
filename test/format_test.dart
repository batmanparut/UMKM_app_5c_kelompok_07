import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack_mobile/utils/format.dart';

void main() {
  test('format rupiah', () {
    expect(formatRupiah(1500000), 'Rp 1.500.000');
    expect(formatRupiah(-2000), '-Rp 2.000');
  });

  test('parse input ribuan', () {
    expect(parseRibuan('1.500.000'), 1500000);
    expect(parseRibuan(''), 0);
  });

  test('format ringkas', () {
    expect(formatRingkas(1200000), '1,2 jt');
    expect(formatRingkas(15000), '15 rb');
  });
}
