import 'package:flutter_test/flutter_test.dart';
import 'package:moneynote/main.dart';
import 'package:moneynote/screens/home/home_screen.dart';

void main() {
  testWidgets('MoneyNoteApp berhasil ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const MoneyNoteApp());

    expect(find.byType(MoneyNoteApp), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Total Saldo'), findsOneWidget);
  });
}
