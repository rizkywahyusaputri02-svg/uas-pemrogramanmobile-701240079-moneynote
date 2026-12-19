
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:moneynote/providers/auth_provider.dart';
import 'package:moneynote/providers/category_provider.dart';
import 'package:moneynote/providers/transaction_provider.dart';
import 'package:moneynote/providers/budget_provider.dart';
import 'package:moneynote/providers/profile_provider.dart';
import 'package:moneynote/services/notification_service.dart';

import '../transactions/transaction_screen.dart';
import '../statistics/statistics_screen.dart';
import '../budget/budget_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/notification_settings_screen.dart';
import '../categories/category_management_screen.dart';
import '../history/monthly_history_screen.dart';
import '../../widgets/user_avatar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  late DateTime selectedMonth;

  final Color blue = const Color(0xFF3979F6);
  final Color darkBlue = const Color(0xFF17264A);
  final Color background = const Color(0xFFF3F6FF);
  final Color muted = const Color(0xFF8995AE);

  static const List<String> monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String get monthKey {
    return '${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}';
  }

  String get currentMonth {
    return '${monthNames[selectedMonth.month - 1]} ${selectedMonth.year}';
  }

  String rupiah(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${negative ? '-' : ''}Rp$buffer';
  }

  @override
  void initState() {
    super.initState();

    // Periode awal selalu mengikuti bulan dan tahun sekarang.
    final now = DateTime.now();
    selectedMonth = DateTime(now.year, now.month);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final auth = context.read<AuthProvider>();
      final profile = context.read<ProfileProvider>();
      final transactions = context.read<TransactionProvider>();
      final budgets = context.read<BudgetProvider>();

      final userId = auth.userId;
      if (userId == null) return;

      await Future.wait([
        profile.loadProfile(userId),
        transactions.loadTransactions(userId, month: monthKey),
        budgets.loadBudgets(userId, monthKey),
      ]);

      await NotificationService.instance.start(userId);
    });
  }

  // PEMILIHAN BULAN DAN TAHUN BERANDA

  Future<void> _selectMonth() async {
    final now = DateTime.now();

    int temporaryMonth = selectedMonth.month;
    int temporaryYear = selectedMonth.year;

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final years = List<int>.generate(
              21,
              (index) => now.year + index,
            );

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text(
                'Pilih Periode',
                style: TextStyle(
                  color: Color(0xFF17264A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih bulan dan tahun yang ingin ditampilkan.',
                    style: TextStyle(
                      color: Color(0xFF8995AE),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Bulan',
                    style: TextStyle(
                      color: Color(0xFF17264A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6FF),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: temporaryMonth,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(13),
                        items: List.generate(
                          monthNames.length,
                          (index) => DropdownMenuItem<int>(
                            value: index + 1,
                            child: Text(monthNames[index]),
                          ),
                        ),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            temporaryMonth = value;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tahun',
                    style: TextStyle(
                      color: Color(0xFF17264A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6FF),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: temporaryYear,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(13),
                        items: years.map((year) {
                          return DropdownMenuItem<int>(
                            value: year,
                            child: Text(year.toString()),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            temporaryYear = value;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      color: Color(0xFF8995AE),
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3979F6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      DateTime(temporaryYear, temporaryMonth),
                    );
                  },
                  child: const Text('Terapkan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected == null || !mounted) return;

    if (selected.year == selectedMonth.year &&
        selected.month == selectedMonth.month) {
      return;
    }

    setState(() {
      selectedMonth = DateTime(selected.year, selected.month);
    });

    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final transactions = context.read<TransactionProvider>();
    final budgets = context.read<BudgetProvider>();

    try {
      await Future.wait([
        transactions.loadTransactions(userId, month: monthKey),
        budgets.loadBudgets(userId, monthKey),
      ]);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat data periode: $e'),
        ),
      );
    }
  }

  Future<void> _openCategories() async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    setState(() => selectedIndex = 5);
    await context.read<CategoryProvider>().loadCategories(userId);
  }

  Future<void> _openTransactions() async {
    if (!mounted) return;

    final categoryProvider = context.read<CategoryProvider>();
    final transactionProvider = context.read<TransactionProvider>();
    final userId = context.read<AuthProvider>().userId;

    if (userId == null) return;

    setState(() => selectedIndex = 1);

    await categoryProvider.loadCategories(userId);

    if (!mounted) return;

    await transactionProvider.loadTransactions(userId);
  }

  Future<void> _showOpeningBalanceDialog() async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final profileProvider = context.read<ProfileProvider>();

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return _OpeningBalanceDialog(
          initialBalance: profileProvider.openingBalance,
        );
      },
    );

    if (result == null || !mounted) return;

    try {
      await profileProvider.updateOpeningBalance(
        userId: userId,
        amount: result,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saldo awal berhasil diperbarui.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan saldo awal: $e'),
        ),
      );
    }
  }

  void _navigateFromProfile(int index) {
    if (index == 5) {
      _openCategories();
    } else {
      setState(() => selectedIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;

    return Material(
      color: background,
      child: Scaffold(
        backgroundColor: background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Positioned.fill(
                  child: _buildBackground(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  ),
                ),
                Row(
                  children: [
                    if (isDesktop) _buildSidebar(),
                    Expanded(
                      child: SafeArea(
                        top: true,
                        bottom: false,
                        child: selectedIndex == 1
                            ? const TransactionScreen()
                            : selectedIndex == 2
                                ? const StatisticsScreen()
                                : selectedIndex == 3
                                    ? const BudgetScreen()
                                    : selectedIndex == 4
                                        ? ProfileScreen(
                                            onNavigate:
                                                _navigateFromProfile,
                                          )
                                        : selectedIndex == 5
                                            ? const CategoryManagementScreen()
                                            : selectedIndex == 6
                                                ? const MonthlyHistoryScreen(
                                                    showBudgets: false,
                                                  )
                                                : selectedIndex == 7
                                                    ? const MonthlyHistoryScreen(
                                                        showBudgets: true,
                                                      )
                                                    : selectedIndex == 8
                                                        ? const NotificationSettingsScreen()
                                                        : _buildDashboard(
                                                            isDesktop,
                                                            auth.userName ??
                                                                'Pengguna',
                                                          ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        bottomNavigationBar:
            isDesktop ? null : _buildMobileNavigation(),
      ),
    );
  }

  // LATAR BELAKANG

  Widget _buildBackground(double width, double height) {
    return IgnorePointer(
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              right: width * 0.08,
              top: height * 0.08,
              child: _backgroundCircle(
                210,
                const Color(0xFF3979F6).withValues(alpha: 0.12),
              ),
            ),
            Positioned(
              left: width * 0.08,
              top: height * 0.32,
              child: _backgroundCircle(
                145,
                const Color(0xFFF2A33A).withValues(alpha: 0.11),
              ),
            ),
            Positioned(
              right: width * 0.24,
              bottom: height * 0.10,
              child: _backgroundCircle(
                240,
                const Color(0xFF635BEB).withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              left: width * 0.55,
              bottom: height * 0.38,
              child: _backgroundCircle(
                105,
                const Color(0xFF39BD9A).withValues(alpha: 0.12),
              ),
            ),
            Positioned(
              left: width * 0.30,
              top: height * 0.70,
              child: _backgroundCircle(
                70,
                const Color(0xFF3979F6).withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backgroundCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  // DASHBOARD

  Widget _buildDashboard(bool isDesktop, String userName) {
    final transactions = context.watch<TransactionProvider>();
    final budgets = context.watch<BudgetProvider>();
    final profile = context.watch<ProfileProvider>();

    final openingBalance = profile.openingBalance;
    final balance = openingBalance +
        transactions.totalIncome.toInt() -
        transactions.totalExpense.toInt();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 36 : 22,
        isDesktop ? 28 : 24,
        isDesktop ? 36 : 22,
        30,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1250),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(
                isDesktop,
                (profile.profile?.displayName?.trim().isNotEmpty ?? false)
                    ? profile.profile!.displayName!.trim()
                    : userName,
              ),
              const SizedBox(height: 28),

              // BULAN DAN TAHUN YANG BISA DIPILIH
              InkWell(
                onTap: _selectMonth,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        color: blue,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        currentMonth,
                        style: TextStyle(
                          color: darkBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: muted,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
              _buildBalanceCard(
                isDesktop,
                balance,
                openingBalance,
                transactions,
                profile.isLoading,
              ),
              const SizedBox(height: 22),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildBudgetCard(budgets, transactions),
                    ),
                    const SizedBox(width: 20),
                    Expanded(child: _buildQuickActions()),
                  ],
                )
              else ...[
                _buildBudgetCard(budgets, transactions),
                const SizedBox(height: 18),
                _buildQuickActions(),
              ],
              const SizedBox(height: 26),
              _buildTransactions(transactions),
              const SizedBox(height: 24),
              if (isDesktop) _buildTipsCard(),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader(bool isDesktop, String userName) {
    return Row(
      children: [
        const UserAvatar(
          size: 54,
          fontSize: 29,
          radius: 19,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat datang',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                'Halo, $userName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: darkBlue,
                  fontSize: isDesktop ? 24 : 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: IconButton(
            onPressed: () {},
            icon: Icon(
              Icons.notifications_none_rounded,
              color: darkBlue,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  // KARTU SALDO

  Widget _buildBalanceCard(
    bool isDesktop,
    int balance,
    int openingBalance,
    TransactionProvider provider,
    bool profileLoading,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 30 : 23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3979F6),
            Color(0xFF635BEB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -48,
            child: _circle(
              160,
              Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Positioned(
            right: 55,
            bottom: -72,
            child: _circle(
              140,
              Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Saldo',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 9),
              profileLoading || provider.isLoading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        rupiah(balance),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isDesktop ? 38 : 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
              const SizedBox(height: 12),
              Text(
                'Saldo awal: ${rupiah(openingBalance)}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 13),
              OutlinedButton.icon(
                onPressed: _showOpeningBalanceDialog,
                icon: const Icon(Icons.edit_rounded, size: 15),
                label: const Text('Atur Saldo Awal'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _balanceDetail(
                      Icons.south_west_rounded,
                      'Pemasukan',
                      rupiah(provider.totalIncome.toInt()),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _balanceDetail(
                      Icons.north_east_rounded,
                      'Pengeluaran',
                      rupiah(provider.totalExpense.toInt()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  Widget _balanceDetail(
    IconData icon,
    String title,
    String amount,
  ) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.20),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // KARTU ANGGARAN

  Widget _buildBudgetCard(
    BudgetProvider budgetProvider,
    TransactionProvider transactionProvider,
  ) {
    final budgets = budgetProvider.budgets;

    num totalBudget = 0;
    num totalSpent = 0;

    for (final budget in budgets) {
      totalBudget += budget.amount;

      for (final transaction in transactionProvider.transactions) {
        if (transaction.type == 'expense' &&
            transaction.categoryId == budget.categoryId) {
          totalSpent += transaction.amount;
        }
      }
    }

    final percentage = totalBudget <= 0
        ? 0.0
        : (totalSpent / totalBudget).clamp(0.0, 1.0);

    final percentText = totalBudget <= 0
        ? 0
        : ((totalSpent / totalBudget) * 100).round();

    return _card(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              _smallIcon(
                Icons.savings_rounded,
                const Color(0xFFFFF0D7),
                const Color(0xFFF2A33A),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  'Anggaran Bulanan',
                  style: TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '$percentText%',
                style: TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 10,
              backgroundColor: const Color(0xFFE8EEFC),
              valueColor: AlwaysStoppedAnimation(
                totalBudget > 0 && totalSpent > totalBudget
                    ? Colors.red
                    : blue,
              ),
            ),
          ),
          const SizedBox(height: 13),
          if (budgetProvider.isLoading)
            Text(
              'Memuat anggaran...',
              style: TextStyle(color: muted, fontSize: 11),
            )
          else if (budgets.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Belum ada anggaran bulan ini.',
                style: TextStyle(color: muted, fontSize: 11),
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Terpakai ${rupiah(totalSpent.toInt())}',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ),
                Flexible(
                  child: Text(
                    'Target ${rupiah(totalBudget.toInt())}',
                    textAlign: TextAlign.end,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // MENU CEPAT

  Widget _buildQuickActions() {
    return _card(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 20,
      ),
      child: Row(
        children: [
          _quickAction(
            Icons.add_rounded,
            'Tambah',
            const Color(0xFF3979F6),
            const Color(0xFFE8F0FF),
            _openTransactions,
          ),
          _quickAction(
            Icons.bar_chart_rounded,
            'Statistik',
            const Color(0xFF39BD9A),
            const Color(0xFFE5F8F1),
            () => setState(() => selectedIndex = 2),
          ),
          _quickAction(
            Icons.savings_rounded,
            'Anggaran',
            const Color(0xFFF2A33A),
            const Color(0xFFFFF2DF),
            () => setState(() => selectedIndex = 3),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
    IconData icon,
    String title,
    Color color,
    Color bg,
    VoidCallback action,
  ) {
    return Expanded(
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: color, size: 27),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: darkBlue,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TRANSAKSI TERAKHIR

  Widget _buildTransactions(TransactionProvider provider) {
    final items = provider.transactions.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Transaksi Terakhir',
              style: TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            TextButton(
              onPressed: _openTransactions,
              child: Text('Lihat semua', style: TextStyle(color: blue)),
            ),
          ],
        ),
        _card(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          child: provider.isLoading
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              : items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(22),
                      child: Center(
                        child: Text(
                          'Belum ada transaksi bulan ini.',
                          style: TextStyle(color: muted),
                        ),
                      ),
                    )
                  : Column(
                      children: items.map((item) {
                        final isIncome = item.type == 'income';

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              _smallIcon(
                                isIncome
                                    ? Icons.account_balance_wallet_rounded
                                    : Icons.restaurant_rounded,
                                isIncome
                                    ? const Color(0xFFE5F8F1)
                                    : const Color(0xFFFFF0E8),
                                isIncome
                                    ? const Color(0xFF39BD9A)
                                    : const Color(0xFFE6A64D),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.note?.isNotEmpty == true
                                          ? item.note!
                                          : item.categoryName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: darkBlue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.categoryName,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${isIncome ? '+' : '-'}${rupiah(item.amount)}',
                                style: TextStyle(
                                  color: isIncome
                                      ? const Color(0xFF15966E)
                                      : const Color(0xFFE36B52),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
        ),
      ],
    );
  }

  Widget _buildTipsCard() {
    return _card(
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          const Text('🐱', style: TextStyle(fontSize: 38)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Catat setiap pemasukan dan pengeluaran agar keuanganmu lebih teratur.',
              style: TextStyle(color: darkBlue, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  // KOMPONEN UMUM

  Widget _smallIcon(
    IconData icon,
    Color bg,
    Color iconColor,
  ) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: iconColor, size: 23),
    );
  }

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(20),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.055),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  // SIDEBAR DESKTOP

  Widget _buildSidebar() {
    return Container(
      width: 245,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 30,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🐱  MoneyNote',
            style: TextStyle(
              color: darkBlue,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 42),
          Text(
            'MENU UTAMA',
            style: TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _sidebarItem(Icons.home_rounded, 'Beranda', 0),
          _sidebarItem(Icons.receipt_long_rounded, 'Transaksi', 1),
          _sidebarItem(Icons.bar_chart_rounded, 'Statistik', 2),
          _sidebarItem(Icons.savings_rounded, 'Anggaran', 3),
          _sidebarItem(Icons.person_rounded, 'Profil', 4),
          const Spacer(),
          _card(
            padding: const EdgeInsets.all(15),
            child: Text(
              '🐱 Catat keuanganmu, wujudkan tujuanmu!',
              style: TextStyle(color: darkBlue, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String title,
    int index,
  ) {
    final active = selectedIndex == index ||
        ((selectedIndex == 5 ||
                selectedIndex == 6 ||
                selectedIndex == 7 ||
                selectedIndex == 8) &&
            index == 4);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          if (index == 1) {
            _openTransactions();
          } else {
            setState(() => selectedIndex = index);
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFEAF0FF)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, color: active ? blue : muted),
              const SizedBox(width: 13),
              Text(
                title,
                style: TextStyle(
                  color: active ? blue : muted,
                  fontWeight: active
                      ? FontWeight.bold
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // NAVIGASI MOBILE

  Widget _buildMobileNavigation() {
    return SafeArea(
      top: false,
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x18000000),
              blurRadius: 15,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            _mobileItem(Icons.home_rounded, 'Beranda', 0),
            _mobileItem(Icons.receipt_long_rounded, 'Transaksi', 1),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _openTransactions,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: blue,
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: [
                        BoxShadow(
                          color: blue.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
            _mobileItem(Icons.savings_rounded, 'Anggaran', 3),
            _mobileItem(Icons.bar_chart_rounded, 'Statistik', 2),
            _mobileItem(Icons.person_rounded, 'Profil', 4),
          ],
        ),
      ),
    );
  }

  Widget _mobileItem(
    IconData icon,
    String title,
    int index,
  ) {
    final active = selectedIndex == index ||
        ((selectedIndex == 5 ||
                selectedIndex == 6 ||
                selectedIndex == 7 ||
                selectedIndex == 8) &&
            index == 4);

    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == 1) {
            _openTransactions();
          } else {
            setState(() => selectedIndex = index);
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: active ? blue : muted,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: active ? blue : muted,
                fontSize: 10,
                fontWeight: active
                    ? FontWeight.bold
                    : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// DIALOG SALDO AWAL

class _OpeningBalanceDialog extends StatefulWidget {
  final int initialBalance;

  const _OpeningBalanceDialog({
    required this.initialBalance,
  });

  @override
  State<_OpeningBalanceDialog> createState() =>
      _OpeningBalanceDialogState();
}

class _OpeningBalanceDialogState
    extends State<_OpeningBalanceDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(
      text: widget.initialBalance.toString(),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: const Text(
        'Atur Saldo Awal',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan jumlah uang yang kamu miliki saat mulai menggunakan MoneyNote.',
              style: TextStyle(
                color: Color(0xFF8995AE),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: 'Rp ',
                hintText: 'Contoh: 500000',
                filled: true,
                fillColor: const Color(0xFFF3F6FF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (value) {
                final amount = int.tryParse(value?.trim() ?? '');

                if (amount == null || amount < 0) {
                  return 'Masukkan nominal yang valid.';
                }

                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3979F6),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(
                context,
                int.parse(controller.text.trim()),
              );
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
