import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/budget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final Color blue = const Color(0xFF4B8FF7);
  final Color background = const Color(0xFFF1F6FF);
  final Color darkBlue = const Color(0xFF263B61);

  String selectedMonth = DateFormat('yyyy-MM').format(DateTime.now());

  final NumberFormat rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  String get monthLabel {
    final parts = selectedMonth.split('-');
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }

  String _categoryEmoji(String categoryName) {
    final name = categoryName.toLowerCase();

    if (name.contains('makan') || name.contains('minum')) return '🍔';
    if (name.contains('transport') || name.contains('kendaraan')) return '🚗';
    if (name.contains('belanja')) return '🛍️';
    if (name.contains('kesehatan') || name.contains('obat')) return '🏥';
    if (name.contains('pendidikan') || name.contains('sekolah')) return '🎓';
    if (name.contains('rumah')) return '🏠';
    if (name.contains('hiburan')) return '🎮';
    if (name.contains('tagihan')) return '🧾';
    if (name.contains('pulsa') || name.contains('internet')) return '📱';
    if (name.contains('pakaian')) return '👗';
    if (name.contains('kecantikan') || name.contains('skincare')) return '💄';
    if (name.contains('hewan') || name.contains('kucing')) return '🐱';
    if (name.contains('tabungan')) return '💰';
    if (name.contains('lainnya')) return '✨';

    return '💖';
  }

  Future<void> _loadData() async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final categoryProvider = context.read<CategoryProvider>();
    final budgetProvider = context.read<BudgetProvider>();
    final transactionProvider = context.read<TransactionProvider>();

    await categoryProvider.loadCategories(
      userId,
      type: 'expense',
    );

    if (!mounted) return;

    await budgetProvider.loadBudgets(userId, selectedMonth);

    if (!mounted) return;

    await transactionProvider.loadTransactions(
      userId,
      month: selectedMonth,
    );

    if (mounted) setState(() {});
  }

  double _getSpent(int categoryId) {
    final transactions = context.read<TransactionProvider>().transactions;

    return transactions
        .where((item) =>
            item.categoryId == categoryId &&
            item.type == 'expense')
        .fold<double>(
          0,
          (total, item) => total + item.amount,
        );
  }

  double _totalSpent(List<Budget> budgets) {
    return budgets.fold<double>(
      0,
      (total, budget) => total + _getSpent(budget.categoryId),
    );
  }

  Future<void> _changeMonth() async {
    final parts = selectedMonth.split('-');

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
      ),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Pilih bulan',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: blue,
              onPrimary: Colors.white,
              surface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || picked == null) return;

    setState(() {
      selectedMonth = DateFormat('yyyy-MM').format(picked);
    });

    await _loadData();
  }

  Future<void> _showBudgetDialog({Budget? budget}) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final categoryProvider = context.read<CategoryProvider>();
    final categories = categoryProvider.expenseCategories;

    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori pengeluaran belum tersedia.'),
        ),
      );
      return;
    }

    int? selectedCategoryId = budget?.categoryId ?? categories.first.id;

    final amountController = TextEditingController(
      text: budget == null ? '' : budget.amount.toString(),
    );

    // Catatan otomatis terisi saat mengedit anggaran.
    final noteController = TextEditingController(
      text: budget?.note ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              title: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: blue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      budget == null
                          ? Icons.add_rounded
                          : Icons.edit_rounded,
                      color: blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      budget == null ? 'Tambah Anggaran' : 'Edit Anggaran',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkBlue,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kategori Pengeluaran',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: selectedCategoryId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: background,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem<int>(
                            value: category.id,
                            child: Row(
                              children: [
                                Text(
                                  _categoryEmoji(category.name),
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    category.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: budget != null
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedCategoryId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Nominal Anggaran',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          prefixText: 'Rp ',
                          hintText: 'Contoh: 500000',
                          filled: true,
                          fillColor: background,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 15,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (value) {
                          final amount = int.tryParse(
                            (value ?? '').replaceAll(
                              RegExp(r'[^0-9]'),
                              '',
                            ),
                          );

                          if (amount == null || amount <= 0) {
                            return 'Masukkan nominal yang valid';
                          }
                          return null;
                        },
                      ),

                      // Catatan opsional, selalu tersedia.
                      const SizedBox(height: 18),
                      const Text(
                        'Catatan (Opsional)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: noteController,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'Contoh: Keperluan mendadak, hadiah, dll.',
                          prefixIcon: const Icon(
                            Icons.edit_note_rounded,
                            color: Color(0xFF4B8FF7),
                          ),
                          filled: true,
                          fillColor: background,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 15,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: blue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              color: blue,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Periode: $monthLabel',
                                style: TextStyle(
                                  color: darkBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    if (selectedCategoryId == null) return;

                    final amount = int.parse(
                      amountController.text.replaceAll(
                        RegExp(r'[^0-9]'),
                        '',
                      ),
                    );

                    final category = categories.firstWhere(
                      (item) => item.id == selectedCategoryId,
                    );

                    final budgetProvider =
                        this.context.read<BudgetProvider>();

                    final newBudget = Budget(
                      id: budget?.id,
                      userId: userId,
                      categoryId: category.id!,
                      categoryName: category.name,
                      amount: amount,
                      month: selectedMonth,
                      note: noteController.text.trim(),
                      createdAt: budget?.createdAt ??
                          DateTime.now().toIso8601String(),
                    );

                    try {
                      if (budget == null) {
                        await budgetProvider.addBudget(
                          budget: newBudget,
                        );
                      } else {
                        await budgetProvider.updateBudget(
                          budget: newBudget,
                        );
                      }

                      if (!mounted || !dialogContext.mounted) return;

                      Navigator.pop(dialogContext);
                      await _loadData();

                      if (!mounted) return;

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF263B61),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          content: Text(
                            budget == null
                                ? 'Anggaran berhasil ditambahkan 💖'
                                : 'Anggaran berhasil diperbarui ✨',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal menyimpan anggaran: $e'),
                        ),
                      );
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
    noteController.dispose();
  }

  Future<void> _deleteBudget(Budget budget) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null || budget.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text(
          'Hapus Anggaran?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Anggaran ${budget.categoryName} akan dihapus. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      await context.read<BudgetProvider>().deleteBudget(
        budgetId: budget.id!,
        userId: userId,
      );

      await _loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anggaran berhasil dihapus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus anggaran: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgets = context.watch<BudgetProvider>().budgets;

    final spent = _totalSpent(budgets);

    final budgetTotal = budgets.fold<double>(
      0,
      (total, item) => total + item.amount,
    );

    final remaining = budgetTotal - spent;

    return Container(
      color: background,
      child: Stack(
        children: [
          Positioned(
            top: -65,
            right: -55,
            child: _decorationCircle(210, blue.withValues(alpha: 0.07)),
          ),
          Positioned(
            top: 300,
            left: -75,
            child: _decorationCircle(
              170,
              const Color(0xFF8AB8FF).withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            bottom: 40,
            right: -45,
            child: _decorationCircle(
              140,
              const Color(0xFFB6CFFF).withValues(alpha: 0.12),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 14,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Anggaran',
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                                color: darkBlue,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Atur pengeluaran agar keuangan terkendali.',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Pemilih bulan
                    InkWell(
                      onTap: _changeMonth,
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: blue.withValues(alpha: 0.07),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 35,
                              height: 35,
                              decoration: BoxDecoration(
                                color: blue.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.calendar_month_rounded,
                                color: blue,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Text(
                              monthLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: darkBlue,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: blue,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Ringkasan anggaran
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 700;

                        final cards = [
                          _summaryCard(
                            'Total Anggaran',
                            rupiah.format(budgetTotal),
                            Icons.account_balance_wallet_rounded,
                            blue,
                            isMainCard: true,
                          ),
                          _summaryCard(
                            'Total Terpakai',
                            rupiah.format(spent),
                            Icons.shopping_bag_rounded,
                            Colors.orange,
                          ),
                          _summaryCard(
                            'Sisa Anggaran',
                            rupiah.format(remaining),
                            Icons.savings_rounded,
                            remaining < 0 ? Colors.red : Colors.green,
                          ),
                        ];

                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: cards
                                .map(
                                  (card) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: card,
                                    ),
                                  ),
                                )
                                .toList(),
                          );
                        }

                        return Column(
                          children: cards
                              .map(
                                (card) => Padding(
                                  padding: const EdgeInsets.only(bottom: 13),
                                  child: card,
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),

                    const SizedBox(height: 30),

                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 25,
                          decoration: BoxDecoration(
                            color: blue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Daftar Anggaran',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: darkBlue,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: blue.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${budgets.length} kategori',
                            style: TextStyle(
                              color: blue,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    if (budgets.isEmpty)
                      _emptyState()
                    else
                      ...budgets.map((budget) {
                        final categorySpent = _getSpent(budget.categoryId);
                        final categoryRemaining =
                            budget.amount - categorySpent;

                        final percentage = budget.amount <= 0
                            ? 0.0
                            : categorySpent / budget.amount;

                        final overBudget = percentage > 1;
                        final warning = percentage >= 0.8;

                        final statusColor = overBudget
                            ? Colors.red
                            : warning
                                ? Colors.orange
                                : Colors.green;

                        return _budgetCard(
                          budget: budget,
                          categorySpent: categorySpent,
                          remaining: categoryRemaining,
                          percentage: percentage,
                          statusColor: statusColor,
                          overBudget: overBudget,
                          warning: warning,
                        );
                      }),
                  ],
                ),
              ),
            ),
          ),

          // Tombol tambah anggaran kanan bawah
          Positioned(
            right: 24,
            bottom: 24,
            child: FloatingActionButton.extended(
              onPressed: () => _showBudgetDialog(),
              backgroundColor: blue,
              foregroundColor: Colors.white,
              elevation: 6,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Tambah Anggaran',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorationCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color, {
    bool isMainCard = false,
  }) {
    return Container(
      height: 125,
      decoration: BoxDecoration(
        gradient: isMainCard
            ? const LinearGradient(
                colors: [
                  Color(0xFF4B8FF7),
                  Color(0xFF7569E8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isMainCard ? null : Colors.white,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned(
              right: -25,
              top: -38,
              child: _decorationCircle(
                115,
                (isMainCard ? Colors.white : color)
                    .withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              right: 35,
              bottom: -55,
              child: _decorationCircle(
                105,
                (isMainCard ? Colors.white : color)
                    .withValues(alpha: 0.07),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isMainCard
                          ? Colors.white.withValues(alpha: 0.20)
                          : color.withValues(alpha: 0.12),
                    ),
                    child: Icon(
                      icon,
                      color: isMainCard ? Colors.white : color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: isMainCard
                                ? Colors.white.withValues(alpha: 0.90)
                                : Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 9),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            value,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: isMainCard ? Colors.white : darkBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _budgetCard({
    required Budget budget,
    required double categorySpent,
    required double remaining,
    required double percentage,
    required Color statusColor,
    required bool overBudget,
    required bool warning,
  }) {
    final hasNote = budget.note.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: blue.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _categoryEmoji(budget.categoryName),
                    style: const TextStyle(fontSize: 25),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.categoryName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: darkBlue,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Anggaran ${rupiah.format(budget.amount)}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: Colors.grey.shade600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _showBudgetDialog(budget: budget);
                  } else if (value == 'delete') {
                    _deleteBudget(budget);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 9),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: Colors.red,
                        ),
                        SizedBox(width: 9),
                        Text('Hapus'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Catatan hanya ditampilkan jika pengguna mengisinya.
          if (hasNote) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 17,
                  color: blue,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    budget.note.trim(),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terpakai',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
              Text(
                '${(percentage * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              minHeight: 13,
              backgroundColor: const Color(0xFFEAF0FA),
              valueColor: AlwaysStoppedAnimation(statusColor),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Icon(
                overBudget
                    ? Icons.warning_rounded
                    : warning
                        ? Icons.info_outline_rounded
                        : Icons.check_circle_outline_rounded,
                color: statusColor,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  overBudget
                      ? 'Melebihi anggaran sebesar ${rupiah.format(-remaining)}'
                      : warning
                          ? 'Perhatian, anggaran hampir habis.'
                          : 'Sisa anggaran ${rupiah.format(remaining)}',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 45,
        horizontal: 25,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 95,
            height: 95,
            decoration: BoxDecoration(
              color: blue.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.savings_outlined,
              size: 48,
              color: blue,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Belum Ada Anggaran',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: darkBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tekan tombol Tambah Anggaran di bawah\nuntuk mengontrol pengeluaran bulananmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
