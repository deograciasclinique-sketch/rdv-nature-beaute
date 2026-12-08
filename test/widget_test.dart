import 'package:flutter_test/flutter_test.dart';
import 'package:rdv_nature_beaute/utils.dart';

void main() {
  test('Format des montants', () {
    expect(money(2500), '2 500 F');
    expect(money(150000), '150 000 F');
  });

  test('Comparaison des versions', () {
    expect(isNewer('1.0.0', '1.1.0'), true);
    expect(isNewer('1.2.0', '1.1.9'), false);
  });
}
