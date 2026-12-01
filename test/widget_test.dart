import 'package:flutter_test/flutter_test.dart';
import 'package:akilli_sera/models.dart';

void main() {
  test('eşik seviyeleri', () {
    const s = AppSettings();
    expect(s.tempLevel(10), Level.low);
    expect(s.tempLevel(24), Level.ok);
    expect(s.tempLevel(35), Level.high);
    expect(s.humLevel(null), Level.unknown);
  });
}
