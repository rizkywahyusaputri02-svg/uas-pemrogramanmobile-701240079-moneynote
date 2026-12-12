import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:moneynote/theme/app_theme.dart';
import 'package:moneynote/screens/auth/auth_gate.dart';

import 'package:moneynote/providers/auth_provider.dart';
import 'package:moneynote/providers/profile_provider.dart';
import 'package:moneynote/providers/category_provider.dart';
import 'package:moneynote/providers/transaction_provider.dart';
import 'package:moneynote/providers/budget_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MoneyNoteApp());
}

class MoneyNoteApp extends StatelessWidget {
  const MoneyNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'MoneyNote',
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
      ),
    );
  }
}
