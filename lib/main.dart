import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'package:intl/date_symbol_data_local.dart';
import 'package:moneynote/theme/app_theme.dart';
import 'package:moneynote/screens/auth/auth_gate.dart';

import 'package:moneynote/providers/auth_provider.dart';
import 'package:moneynote/providers/profile_provider.dart';
import 'package:moneynote/providers/category_provider.dart';
import 'package:moneynote/providers/transaction_provider.dart';
import 'package:moneynote/providers/budget_provider.dart';
import 'package:moneynote/providers/notification_settings_provider.dart';
import 'package:moneynote/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi format tanggal Bahasa Indonesia.
  await initializeDateFormatting('id', null);
  await initializeDateFormatting('id_ID', null);

  // Konfigurasi database untuk setiap platform.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  } else if (defaultTargetPlatform == TargetPlatform.windows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Siapkan notifikasi (izin baru diminta saat pengguna mengaktifkannya).
  await NotificationService.instance.init();

  runApp(const MoneyNoteApp());
}

class MoneyNoteApp extends StatelessWidget {
  const MoneyNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => BudgetProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationSettingsProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'MoneyNote',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
      ),
    );
  }
}
