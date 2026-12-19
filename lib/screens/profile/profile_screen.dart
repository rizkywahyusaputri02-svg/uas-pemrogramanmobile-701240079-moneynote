import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../models/user_profile.dart';

class ProfileScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const ProfileScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color blue = Color(0xFF2864E8);
  static const Color darkBlue = Color(0xFF17264A);
  static const Color background = Color(0xFFF0F4FF);
  static const Color muted = Color(0xFF77839B);

  static const String _photoPrefix = 'custom_base64:';

  final ImagePicker _picker = ImagePicker();

  bool _hasLoaded = false;

  final List<Map<String, String>> _avatars = [
    {'key': 'cat', 'emoji': '🐱', 'name': 'Kucing'},
    {'key': 'dog', 'emoji': '🐶', 'name': 'Anjing'},
    {'key': 'bear', 'emoji': '🐻', 'name': 'Beruang'},
    {'key': 'rabbit', 'emoji': '🐰', 'name': 'Kelinci'},
    {'key': 'fox', 'emoji': '🦊', 'name': 'Rubah'},
    {'key': 'panda', 'emoji': '🐼', 'name': 'Panda'},
    {'key': 'koala', 'emoji': '🐨', 'name': 'Koala'},
    {'key': 'lion', 'emoji': '🦁', 'name': 'Singa'},
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_hasLoaded) {
      _hasLoaded = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadProfile();
        }
      });
    }
  }

  Future<void> _loadProfile() async {
    final userId = context.read<AuthProvider>().userId;

    if (userId == null || userId.isEmpty) return;

    await context.read<ProfileProvider>().loadProfile(userId);
  }

  String _displayName(UserProfile? profile, AuthProvider auth) {
    final name = profile?.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name;
    }

    return auth.userName ?? 'Pengguna MoneyNote';
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  bool _isCustomPhoto(String? key) {
    return key?.startsWith(_photoPrefix) ?? false;
  }

  Widget _buildAvatar(String? avatarKey, String name) {
    if (_isCustomPhoto(avatarKey)) {
      try {
        final encoded = avatarKey!.substring(_photoPrefix.length);
        final bytes = base64Decode(encoded);

        return ClipOval(
          child: Image.memory(
            bytes,
            width: 82,
            height: 82,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) {
              return _initialAvatar(name);
            },
          ),
        );
      } catch (_) {
        return _initialAvatar(name);
      }
    }

    final avatar = _avatars.firstWhere(
      (item) => item['key'] == avatarKey,
      orElse: () => _avatars.first,
    );

    return Center(
      child: Text(
        avatar['emoji']!,
        style: const TextStyle(fontSize: 43),
      ),
    );
  }

  Widget _initialAvatar(String name) {
    final initial = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : 'M';

    return Container(
      width: 82,
      height: 82,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFF2864E8),
            Color(0xFFF2A33A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 34,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _editName(String userId, String currentName) async {
    final profileProvider = context.read<ProfileProvider>();
    final controller = TextEditingController(text: currentName);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Ubah Nama'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            decoration: InputDecoration(
              hintText: 'Masukkan nama kamu',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null || result.isEmpty || !mounted) return;

    try {
      await profileProvider.updateDisplayName(
        userId: userId,
        displayName: result,
      );

      if (!mounted) return;

      setState(() {});
      _showMessage('Nama profil berhasil diperbarui.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mengubah nama: $e');
    }
  }

  Future<void> _selectAvatar(
    String userId,
    String? currentAvatar,
    String name,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Pilih Foto Profil',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Gunakan foto sendiri atau pilih karakter.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: () => Navigator.pop(sheetContext, 'choose_photo'),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: blue,
                          child: Icon(
                            Icons.photo_library_rounded,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            'Pilih foto dari perangkat',
                            style: TextStyle(
                              color: darkBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Atau pilih karakter',
                    style: TextStyle(
                      color: darkBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _avatars.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, index) {
                    final avatar = _avatars[index];
                    final key = avatar['key']!;
                    final selectedAvatar = currentAvatar == key;

                    return InkWell(
                      onTap: () => Navigator.pop(sheetContext, key),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedAvatar
                                  ? const Color(0xFFDCE8FF)
                                  : const Color(0xFFF1F4FA),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selectedAvatar
                                    ? blue
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              avatar['emoji']!,
                              style: const TextStyle(fontSize: 31),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            avatar['name']!,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;

    if (selected == 'choose_photo') {
      await _pickProfilePhoto(userId);
      return;
    }

    await _saveAvatar(userId, selected);
  }

  Future<void> _pickProfilePhoto(String userId) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 700,
        maxHeight: 700,
        imageQuality: 75,
      );

      if (photo == null || !mounted) return;

      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      if (bytes.isEmpty) {
        _showMessage('Foto tidak dapat dibaca.');
        return;
      }

      final encodedPhoto = '$_photoPrefix${base64Encode(bytes)}';

      await _saveAvatar(userId, encodedPhoto);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal memilih foto: $e');
    }
  }

  Future<void> _saveAvatar(String userId, String avatarKey) async {
    try {
      await context.read<ProfileProvider>().updateAvatar(
        userId: userId,
        avatarKey: avatarKey,
      );

      if (!mounted) return;

      setState(() {});
      _showMessage('Foto profil berhasil diperbarui.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan foto profil: $e');
    }
  }

  Future<void> _editOpeningBalance(String userId) async {
    final provider = context.read<ProfileProvider>();
    final controller = TextEditingController(
      text: provider.openingBalance.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Atur Saldo Awal'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixText: 'Rp ',
              hintText: 'Contoh: 1000000',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(
                  controller.text.replaceAll('.', '').replaceAll(',', ''),
                );

                if (amount == null || amount < 0) return;

                Navigator.pop(dialogContext, amount);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null || !mounted) return;

    try {
      await provider.updateOpeningBalance(
        userId: userId,
        amount: result,
      );

      if (!mounted) return;

      _showMessage('Saldo awal berhasil diperbarui.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan saldo awal: $e');
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari MoneyNote?'),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await context.read<AuthProvider>().logout();
  }

  // Navigasi melalui HomeScreen.
  void _openCategories() {
    widget.onNavigate?.call(5);
  }

  void _openBudgets() {
    widget.onNavigate?.call(3);
  }

  void _openTransactionHistory() {
    widget.onNavigate?.call(6);
  }

  void _openBudgetHistory() {
    widget.onNavigate?.call(7);
  }

  void _openNotificationSettings() {
  widget.onNavigate?.call(8);
}

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Tentang MoneyNote'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 48,
                color: blue,
              ),
              SizedBox(height: 12),
              Text(
                'MoneyNote',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Aplikasi pencatat keuangan pribadi untuk membantu '
                'mengelola pemasukan, pengeluaran, dan anggaran.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              Text(
                'Versi 1.0.0',
                style: TextStyle(color: muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _backgroundCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.055),
            blurRadius: 17,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 7,
          ),
          leading: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE5EDFF),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: blue,
              size: 23,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: darkBlue,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          trailing: trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF71809A),
                size: 25,
              ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildProfileCard({
    required String name,
    required String? avatarKey,
    required String userId,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(25),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _editName(userId, name),
        borderRadius: BorderRadius.circular(25),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: 0.07),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 86,
                height: 86,
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF2864E8),
                      Color(0xFFF2A33A),
                    ],
                  ),
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0F4FF),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: ClipOval(
                    child: SizedBox(
                      width: 82,
                      height: 82,
                      child: _buildAvatar(avatarKey, name),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 17),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkBlue,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Data tersimpan di perangkat ini',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Row(
                      children: [
                        Icon(
                          Icons.edit_rounded,
                          size: 13,
                          color: blue,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Ubah nama',
                          style: TextStyle(
                            color: blue,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ganti foto profil',
                onPressed: () => _selectAvatar(
                  userId,
                  avatarKey,
                  name,
                ),
                icon: const Icon(
                  Icons.camera_alt_rounded,
                  color: blue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ProfileProvider, AuthProvider>(
      builder: (context, profileProvider, auth, child) {
        final profile = profileProvider.profile;
        final userId = auth.userId;

        if (userId == null) {
          return const Material(
            color: background,
            child: Center(
              child: Text('Data pengguna tidak ditemukan.'),
            ),
          );
        }

        final name = _displayName(profile, auth);

        return Material(
          color: background,
          child: Scaffold(
            backgroundColor: background,
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 750;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ClipRect(
                          child: Stack(
                            children: [
                              Positioned(
                                right: -65,
                                top: 80,
                                child: _backgroundCircle(
                                  isDesktop ? 300 : 210,
                                  const Color(0xFF3979F6)
                                      .withValues(alpha: 0.09),
                                ),
                              ),
                              Positioned(
                                left: -100,
                                top: 370,
                                child: _backgroundCircle(
                                  isDesktop ? 280 : 190,
                                  const Color(0xFF635BEB)
                                      .withValues(alpha: 0.08),
                                ),
                              ),
                              Positioned(
                                right: -35,
                                bottom: 70,
                                child: _backgroundCircle(
                                  isDesktop ? 230 : 150,
                                  const Color(0xFF39BD9A)
                                      .withValues(alpha: 0.10),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: RefreshIndicator(
                        onRefresh: _loadProfile,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            isDesktop ? 36 : 22,
                            20,
                            isDesktop ? 36 : 22,
                            35,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 760,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Profil',
                                    style: TextStyle(
                                      color: darkBlue,
                                      fontSize: 27,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  _buildProfileCard(
                                    name: name,
                                    avatarKey: profile?.avatarKey,
                                    userId: userId,
                                  ),
                                  const SizedBox(height: 17),
                                  _menuTile(
                                    icon: Icons.tune_rounded,
                                    title: 'Kelola Kategori',
                                    onTap: _openCategories,
                                  ),
                                  _menuTile(
                                    icon: Icons.schedule_rounded,
                                    title: 'Anggaran Bulanan',
                                    onTap: _openBudgets,
                                  ),
                                  _menuTile(
                                    icon: Icons.notifications_none_rounded,
                                    title: 'Pengaturan Notifikasi',
                                    onTap: _openNotificationSettings,
                                  ),
                                  _menuTile(
                                    icon: Icons.receipt_long_rounded,
                                    title: 'Riwayat Transaksi',
                                    onTap: _openTransactionHistory,
                                  ),
                                  _menuTile(
                                    icon: Icons.pie_chart_rounded,
                                    title: 'Riwayat Anggaran',
                                    onTap: _openBudgetHistory,
                                  ),
                                  _menuTile(
                                    icon: Icons.info_outline_rounded,
                                    title: 'Tentang MoneyNote',
                                    onTap: _showAbout,
                                  ),
                                  const SizedBox(height: 22),
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: () =>
                                          _editOpeningBalance(userId),
                                      icon: const Icon(
                                        Icons.account_balance_wallet_outlined,
                                        size: 17,
                                      ),
                                      label: Text(
                                        'Saldo awal: ${_formatRupiah(profileProvider.openingBalance)}',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: _logout,
                                      icon: const Icon(
                                        Icons.logout_rounded,
                                        color: Color(0xFFE05252),
                                        size: 17,
                                      ),
                                      label: const Text(
                                        'Keluar dari akun',
                                        style: TextStyle(
                                          color: Color(0xFFE05252),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: Column(
                                      children: [
                                        const Text(
                                          'MoneyNote',
                                          style: TextStyle(
                                            color: blue,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Catat uang, tenang hati.',
                                          style: TextStyle(
                                            color: muted.withValues(
                                              alpha: 0.8,
                                            ),
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Versi 1.0.0',
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
