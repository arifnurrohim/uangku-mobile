import 'package:flutter_test/flutter_test.dart';
import 'package:uangku_mobile/core/format.dart';

void main() {
  test('periode fiskal 1-31 mengikuti akhir bulan', () {
    final bounds = periodBounds('2026-02', 31);
    expect(bounds.startString, '2026-02-28');
    expect(bounds.endString, '2026-03-30');
  });

  test('tanggal sebelum mulai masuk periode sebelumnya', () {
    expect(periodKeyForDate('2026-01-30', 31), '2025-12');
    expect(periodKeyForDate('2026-01-31', 31), '2026-01');
  });
}
