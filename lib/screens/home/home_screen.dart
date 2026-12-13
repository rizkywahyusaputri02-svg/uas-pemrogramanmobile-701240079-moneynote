import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:moneynote/providers/category_provider.dart';
import '../transactions/transaction_screen.dart';
import 'package:moneynote/providers/auth_provider.dart';
import 'package:moneynote/providers/transaction_provider.dart';
import 'package:moneynote/providers/budget_provider.dart';
import 'package:moneynote/providers/profile_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final Color blue = const Color(0xFF3979F6);
  final Color darkBlue = const Color(0xFF17264A);
  final Color background = const Color(0xFFF3F6FF);
  final Color muted = const Color(0xFF8995AE);

  String get monthKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  String get currentMonth {
    const months = [
      'Januari', 'Februari', 'Maret', 'April',
      'Mei', 'Juni', 'Juli', 'Agustus',
      'September', 'Oktober', 'November', 'Desember',
    ];

    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.year}';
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

    return '${negative ? '-' : ''}Rp${buffer.toString()}';
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final userId = context.read<AuthProvider>().userId;
      if (userId == null) return;

      await Future.wait([
        context.read<ProfileProvider>().loadProfile(userId),
        context.read<TransactionProvider>().loadTransactions(
          userId,
          month: monthKey,
        ),
        context.read<BudgetProvider>().loadBudgets(
          userId,
          monthKey,
        ),
      ]);
    });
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
      return OpeningBalanceDialog(
        initialBalance: profileProvider.openingBalance,
      );
    },
  );

  if (result == null || !mounted) return;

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
}

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(),
          Expanded(
            child: selectedIndex == 1
                ? const TransactionScreen()
                : selectedIndex == 0
                    ? _buildDashboard(
                        isDesktop,
                        auth.userName ?? 'Pengguna',
                      )
                    : _buildComingSoon(),
          ),
        ],
      ),
      bottomNavigationBar:
          isDesktop ? null : _buildMobileNavigation(),
    );
  }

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
        isDesktop ? 36 : 20,
        isDesktop ? 30 : 38,
        isDesktop ? 36 : 20,
        30,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1250),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isDesktop, userName),
              const SizedBox(height: 26),
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: blue,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    currentMonth,
                    style: TextStyle(
                      color: darkBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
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
                    Expanded(child: _buildBudgetCard(budgets, transactions)),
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
              _buildTipsCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDesktop, String userName) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFE2ECFF),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Text('🐱', style: TextStyle(fontSize: 28)),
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
              Text(
                'Halo, $userName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: darkBlue,
                  fontSize: isDesktop ? 24 : 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        if (isDesktop)
          Text(
            'MoneyNote',
            style: TextStyle(
              color: blue,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
      ],
    );
  }

  Widget _buildBalanceCard(
    bool isDesktop,
    int balance,
    int openingBalance,
    TransactionProvider provider,
    bool profileLoading,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 30 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3979F6), Color(0xFF635BEB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Saldo',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          profileLoading || provider.isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rupiah(balance),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isDesktop ? 36 : 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
          const SizedBox(height: 14),
          Text(
            'Saldo awal: ${rupiah(openingBalance)}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _showOpeningBalanceDialog,
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text('Atur Saldo Awal'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
          const SizedBox(height: 20),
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
    );
  }

  Widget _balanceDetail(
    IconData icon,
    String title,
    String amount,
  ) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 8),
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
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Anggaran Bulanan',
            style: TextStyle(
              color: Color(0xFF17264A),
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: percentage,
            minHeight: 10,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: const Color(0xFFE8EEFC),
            color: totalSpent > totalBudget ? Colors.red : blue,
          ),
          const SizedBox(height: 12),
          Text(
            budgets.isEmpty
                ? 'Belum ada anggaran bulan ini.'
                : 'Terpakai ${rupiah(totalSpent.toInt())} dari ${rupiah(totalBudget.toInt())}',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return _card(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _quickAction(
            Icons.add_circle_rounded,
            'Tambah',
            blue,
            _openTransactions,
          ),
          _quickAction(
            Icons.bar_chart_rounded,
            'Statistik',
            const Color(0xFF39BD9A),
            () {},
          ),
          _quickAction(
            Icons.savings_rounded,
            'Anggaran',
            const Color(0xFFF2A33A),
            () {},
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
    IconData icon,
    String title,
    Color color,
    VoidCallback action,
  ) {
    return InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          Icon(icon, color: color, size: 34),
          const SizedBox(height: 7),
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
    );
  }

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
                fontSize: 17,
              ),
            ),
            TextButton(
              onPressed: _openTransactions,
              child: Text('Lihat semua', style: TextStyle(color: blue)),
            ),
          ],
        ),
        _card(
          child: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? Text(
                      'Belum ada transaksi bulan ini.',
                      style: TextStyle(color: muted),
                    )
                  : Column(
                      children: items.map((item) {
                        final isIncome = item.type == 'income';

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: isIncome
                                ? const Color(0xFFE5F8F1)
                                : const Color(0xFFFFF0E8),
                            child: Text(item.categoryIcon),
                          ),
                          title: Text(
                            item.categoryName,
                            style: TextStyle(
                              color: darkBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(item.note ?? ''),
                          trailing: Text(
                            '${isIncome ? '+' : '-'}${rupiah(item.amount)}',
                            style: TextStyle(
                              color: isIncome
                                  ? const Color(0xFF15966E)
                                  : const Color(0xFFE36B52),
                              fontWeight: FontWeight.bold,
                            ),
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
      child: Row(
        children: [
          const Text('🐱', style: TextStyle(fontSize: 36)),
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

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 245,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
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
            child: Text(
              '🐱 Catat keuanganmu, wujudkan tujuanmu!',
              style: TextStyle(color: darkBlue, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(IconData icon, String title, int index) {
    final active = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          if (index == 1) {
            _openTransactions();
          } else if (index == 0) {
            setState(() => selectedIndex = 0);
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
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileNavigation() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 8),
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
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: blue,
                    borderRadius: BorderRadius.circular(18),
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
          _mobileItem(Icons.bar_chart_rounded, 'Statistik', 2),
          _mobileItem(Icons.person_rounded, 'Profil', 4),
        ],
      ),
    );
  }

  Widget _mobileItem(IconData icon, String title, int index) {
    final active = selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == 1) {
            _openTransactions();
          } else if (index == 0) {
            setState(() => selectedIndex = 0);
          } else {
            setState(() => selectedIndex = index);
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? blue : muted, size: 22),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: active ? blue : muted,
                fontSize: 10,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComingSoon() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction_rounded, size: 48, color: blue),
          const SizedBox(height: 12),
          Text(
            'Halaman sedang disiapkan',
            style: TextStyle(
              color: darkBlue,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Fitur ini akan segera tersedia.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => setState(() => selectedIndex = 0),
            child: const Text('Kembali ke Beranda'),
          ),
        ],
      ),
    );
  }
}
class OpeningBalanceDialog extends StatefulWidget {
  final int initialBalance;

  const OpeningBalanceDialog({
    super.key,
    required this.initialBalance,
  });

  @override
  State<OpeningBalanceDialog> createState() =>
      _OpeningBalanceDialogState();
}

class _OpeningBalanceDialogState
    extends State<OpeningBalanceDialog> {
  late final TextEditingController controller;
  final formKey = GlobalKey<FormState>();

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
                if (value == null || value.trim().isEmpty) {
                  return 'Saldo awal harus diisi.';
                }

                final amount = int.tryParse(value.trim());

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