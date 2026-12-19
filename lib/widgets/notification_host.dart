import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/notification_service.dart';

/// Membungkus layar utama untuk menyiapkan notifikasi akun yang sedang
/// login: membangun jadwal saat dibuka, memperbaruinya saat aplikasi kembali
/// ke layar depan, dan menampilkan pesan cadangan di dalam aplikasi.
class NotificationHost extends StatefulWidget {
  final Widget child;

  const NotificationHost({super.key, required this.child});

  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends State<NotificationHost>
    with WidgetsBindingObserver {
  StreamSubscription<InAppAlert>? _alertSubscription;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _alertSubscription =
        NotificationService.instance.inAppAlerts.listen(_showInAppAlert);

    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    }
  }

  Future<void> _sync() async {
    if (!mounted) return;

    final userId = context.read<AuthProvider>().userId;
    if (userId == null || userId.isEmpty) return;

    await NotificationService.instance.start(userId);
  }

  void _showInAppAlert(InAppAlert alert) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);

    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              alert.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(alert.body),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alertSubscription?.cancel();
    NotificationService.instance.stopTicker();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
