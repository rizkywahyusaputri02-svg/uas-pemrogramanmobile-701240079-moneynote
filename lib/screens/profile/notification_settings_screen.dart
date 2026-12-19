
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/notification_settings_provider.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final userId = context.read<AuthProvider>().userId;

      if (userId != null && userId.isNotEmpty) {
        context.read<NotificationSettingsProvider>().load(userId);
      }
    });
  }

  Future<void> _pickTime({
    required int hour,
    required int minute,
    required bool isDaily,
  }) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );

    if (selected == null || !mounted) return;

    final provider =
        context.read<NotificationSettingsProvider>();

    if (isDaily) {
      await provider.setDailyTime(
        selected.hour,
        selected.minute,
      );
    } else {
      await provider.setTransactionTime(
        selected.hour,
        selected.minute,
      );
    }
  }

  Future<void> _toggle(
    NotificationToggle toggle,
    bool enabled,
  ) async {
    final success = await context
        .read<NotificationSettingsProvider>()
        .setEnabled(toggle, enabled);

    if (!mounted) return;

    if (!success && enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifikasi belum dapat diaktifkan. Periksa izin notifikasi.',
          ),
        ),
      );
    }
  }

  Future<void> _sendTest() async {
    final success = await context
        .read<NotificationSettingsProvider>()
        .sendTestNotification();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Notifikasi percobaan berhasil dikirim.'
              : 'Izin notifikasi belum diberikan.',
        ),
      ),
    );
  }

  String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationSettingsProvider>(
      builder: (context, provider, child) {
        final settings = provider.settings;

        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (settings == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.notifications_off_outlined,
                    size: 48,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    provider.errorMessage ??
                        'Pengaturan notifikasi belum tersedia.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final userId =
                          context.read<AuthProvider>().userId;

                      if (userId != null && userId.isNotEmpty) {
                        provider.load(userId);
                      }
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 900;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 18,
                vertical: 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 850,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pengaturan Notifikasi',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Atur pengingat agar kamu tidak melewatkan '
                        'informasi penting keuanganmu.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),

                      _sectionCard(
                        title: 'Pengingat Harian',
                        subtitle:
                            'Pengingat untuk mencatat dan memeriksa keuangan.',
                        icon: Icons.calendar_today_outlined,
                        children: [
                          _switchTile(
                            title: 'Aktifkan pengingat harian',
                            subtitle:
                                'Ingatkan saya untuk mengelola keuangan.',
                            value: settings.dailyEnabled,
                            onChanged: (value) => _toggle(
                              NotificationToggle.daily,
                              value,
                            ),
                          ),
                          if (settings.dailyEnabled)
                            _timeTile(
                              title: 'Waktu pengingat',
                              time: _formatTime(
                                settings.dailyHour,
                                settings.dailyMinute,
                              ),
                              onTap: () => _pickTime(
                                hour: settings.dailyHour,
                                minute: settings.dailyMinute,
                                isDaily: true,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      _sectionCard(
                        title: 'Notifikasi Transaksi',
                        subtitle:
                            'Pengingat terkait aktivitas transaksi.',
                        icon: Icons.receipt_long_outlined,
                        children: [
                          _switchTile(
                            title: 'Pengingat transaksi',
                            subtitle:
                                'Aktifkan notifikasi transaksi keuangan.',
                            value: settings.transactionEnabled,
                            onChanged: (value) => _toggle(
                              NotificationToggle.transaction,
                              value,
                            ),
                          ),
                          if (settings.transactionEnabled)
                            _timeTile(
                              title: 'Waktu pengingat',
                              time: _formatTime(
                                settings.transactionHour,
                                settings.transactionMinute,
                              ),
                              onTap: () => _pickTime(
                                hour: settings.transactionHour,
                                minute: settings.transactionMinute,
                                isDaily: false,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      _sectionCard(
                        title: 'Peringatan Anggaran',
                        subtitle:
                            'Dapatkan pemberitahuan ketika penggunaan '
                            'anggaran mendekati atau melewati batas.',
                        icon: Icons.account_balance_wallet_outlined,
                        children: [
                          _switchTile(
                            title: 'Anggaran mencapai 80%',
                            subtitle:
                                'Peringatan ketika anggaran hampir mencapai batas.',
                            value: settings.budget80Enabled,
                            onChanged: (value) => _toggle(
                              NotificationToggle.budget80,
                              value,
                            ),
                          ),
                          const Divider(height: 1),
                          _switchTile(
                            title: 'Anggaran mencapai 100%',
                            subtitle:
                                'Peringatan ketika anggaran sudah mencapai batas.',
                            value: settings.budget100Enabled,
                            onChanged: (value) => _toggle(
                              NotificationToggle.budget100,
                              value,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      _sectionCard(
                        title: 'Izin Notifikasi',
                        subtitle:
                            'Pengaturan izin agar pengingat dapat berjalan.',
                        icon: Icons.notifications_active_outlined,
                        children: [
                          ListTile(
                            leading: Icon(
                              provider.exactAlarmAllowed
                                  ? Icons.check_circle_outline
                                  : Icons.warning_amber_rounded,
                              color: provider.exactAlarmAllowed
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            title: const Text(
                              'Izin alarm terjadwal',
                            ),
                            subtitle: Text(
                              provider.exactAlarmAllowed
                                  ? 'Izin alarm sudah tersedia.'
                                  : 'Izin diperlukan untuk jadwal yang tepat.',
                            ),
                            trailing: provider.exactAlarmAllowed
                                ? null
                                : TextButton(
                                    onPressed: () {
                                      provider
                                          .requestExactAlarmPermission();
                                    },
                                    child: const Text('Aktifkan'),
                                  ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.notifications_outlined,
                            ),
                            title: const Text(
                              'Coba notifikasi',
                            ),
                            subtitle: const Text(
                              'Kirim notifikasi percobaan ke perangkat.',
                            ),
                            trailing: TextButton(
                              onPressed: provider.isSaving
                                  ? null
                                  : _sendTest,
                              child: const Text('Coba'),
                            ),
                          ),
                        ],
                      ),

                      if (provider.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          provider.errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),
                      if (provider.isSaving)
                        const Center(
                          child: CircularProgressIndicator(),
                        ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _switchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 2,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12),
      ),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _timeTile({
    required String title,
    required String time,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: const Text(
        'Ketuk untuk mengubah waktu.',
        style: TextStyle(fontSize: 12),
      ),
      trailing: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(
          Icons.access_time,
          size: 17,
        ),
        label: Text(time),
      ),
    );
  }
}
