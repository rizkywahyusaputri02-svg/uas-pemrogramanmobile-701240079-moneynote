
import 'package:flutter_test/flutter_test.dart';
import 'package:moneynote/theme/app_theme.dart';

void main() {
  test('Tema MoneyNote berhasil dimuat', () {
    expect(AppTheme.lightTheme, isNotNull);
  });
}
