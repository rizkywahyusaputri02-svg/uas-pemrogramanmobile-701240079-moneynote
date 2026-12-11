import 'package:flutter_test/flutter_test.dart';
import 'package:moneynote/main.dart';

void main() {
  testWidgets('MoneyNoteApp berhasil ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const MoneyNoteApp());

    expect(find.text('MoneyNote'), findsOneWidget);
    expect(find.text('Total Saldo'), findsOneWidget);
  });
}
