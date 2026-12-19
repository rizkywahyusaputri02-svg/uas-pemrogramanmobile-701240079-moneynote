
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final Color blue = const Color(0xFF3979F6);
  final Color darkBlue = const Color(0xFF17264A);
  final Color muted = const Color(0xFF8995AE);

  static const List<String> monthNames = [
    'Semua Bulan',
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

  String filterType = 'all';
  String keyword = '';

  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final userId = context.read<AuthProvider>().userId;
      if (userId == null) return;

      context.read<CategoryProvider>().loadCategories(userId);
      context.read<TransactionProvider>().loadTransactions(userId);
    });
  }

  String rupiah(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${value < 0 ? '-' : ''}Rp$buffer';
  }

  String formatDate(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;

    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.year}';
  }

  DateTime? parseTransactionDate(String date) {
    return DateTime.tryParse(date);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final userId = context.watch<AuthProvider>().userId;

    // Filter transaksi berdasarkan bulan dan tahun.
    final periodTransactions = provider.transactions.where((item) {
      final date = parseTransactionDate(item.transactionDate);
      if (date == null) return false;

      return date.year == selectedYear &&
          date.month == selectedMonth;
    }).toList();

    // Ringkasan mengikuti periode yang dipilih.
    final periodIncome = periodTransactions
        .where((item) => item.type == 'income')
        .fold<double>(0, (total, item) => total + item.amount);

    final periodExpense = periodTransactions
        .where((item) => item.type == 'expense')
        .fold<double>(0, (total, item) => total + item.amount);

    // Pencarian dan filter jenis transaksi.
    final transactions = periodTransactions.where((item) {
      final matchesType =
          filterType == 'all' || item.type == filterType;

      final search = keyword.toLowerCase();

      final matchesKeyword =
          item.categoryName.toLowerCase().contains(search) ||
          (item.note ?? '').toLowerCase().contains(search);

      return matchesType && matchesKeyword;
    }).toList();

    // Urutkan transaksi terbaru di atas.
    transactions.sort((a, b) {
      final dateA = parseTransactionDate(a.transactionDate);
      final dateB = parseTransactionDate(b.transactionDate);

      if (dateA == null || dateB == null) return 0;
      return dateB.compareTo(dateA);
    });

    final years = <int>{
      DateTime.now().year,
      ...provider.transactions.map((item) {
        return parseTransactionDate(item.transactionDate)?.year;
      }).whereType<int>(),
    }.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FF),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        elevation: 5,
        onPressed: userId == null ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Transaksi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: TransactionBackgroundPainter(),
              ),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: Color(0xFF3979F6),
              onRefresh: () async {
                if (userId != null) {
                  await context
                      .read<TransactionProvider>()
                      .loadTransactions(userId);
                }
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                children: [
                  _buildHeader(),

                  const SizedBox(height: 22),

                  _buildPeriodFilter(years),

                  const SizedBox(height: 18),

                  _buildSummary(
                    periodIncome,
                    periodExpense,
                  ),

                  const SizedBox(height: 25),

                  _buildSearch(),

                  const SizedBox(height: 18),

                  _buildFilters(),

                  const SizedBox(height: 26),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Riwayat Transaksi',
                          style: TextStyle(
                            color: darkBlue,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${transactions.length} transaksi',
                          style: TextStyle(
                            color: blue,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (provider.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(35),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (provider.errorMessage != null)
                    _emptyMessage(provider.errorMessage!)
                  else if (transactions.isEmpty)
                    _emptyMessage(
                      keyword.isNotEmpty
                          ? 'Transaksi tidak ditemukan. Coba kata kunci lain.'
                          : 'Belum ada transaksi pada periode ini.',
                    )
                  else
                    ...transactions.map(_transactionCard),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catatan Keuangan',
                style: TextStyle(
                  color: darkBlue,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pantau setiap pemasukan dan pengeluaranmu.',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(
        width: 58,
        height: 58,
      ),
      ],
    );
  }

  Widget _buildPeriodFilter(List<int> years) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8095C5).withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: blue,
                size: 19,
              ),
              const SizedBox(width: 8),
              Text(
                'Pilih Periode Transaksi',
                style: TextStyle(
                  color: darkBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedMonth,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Bulan',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFFE5EAF5),
                      ),
                    ),
                  ),
                  items: List.generate(12, (index) {
                    final month = index + 1;

                    return DropdownMenuItem<int>(
                      value: month,
                      child: Text(
                        monthNames[month],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      selectedMonth = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedYear,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Tahun',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFFE5EAF5),
                      ),
                    ),
                  ),
                  items: years.map((year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text(
                        year.toString(),
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      selectedYear = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  selectedMonth = DateTime.now().month;
                  selectedYear = DateTime.now().year;
                  filterType = 'all';
                  keyword = '';
                });
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Kembali ke bulan ini'),
              style: TextButton.styleFrom(
                foregroundColor: blue,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(double income, double expense) {
    final balance = (income - expense).toInt();

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3979F6),
            Color(0xFF625CEB),
          ],
        ),
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -48,
            top: -65,
            child: _circle(
              165,
              Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Positioned(
            right: 55,
            bottom: -105,
            child: _circle(
              155,
              Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            left: 145,
            top: 75,
            child: _circle(
              55,
              Colors.white.withValues(alpha: 0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'Ringkasan Keuangan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Selisih Pemasukan dan Pengeluaran',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 7),
              FittedBox(
                child: Text(
                  rupiah(balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _summaryItem(
                      'Pemasukan',
                      income,
                      Icons.south_west_rounded,
                      const Color(0xFFB9F4DD),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryItem(
                      'Pengeluaran',
                      expense,
                      Icons.north_east_rounded,
                      const Color(0xFFFFD0C7),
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
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _summaryItem(
    String title,
    double amount,
    IconData icon,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 17,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rupiah(amount.toInt()),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8095C5).withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        onChanged: (value) {
          setState(() => keyword = value);
        },
        decoration: InputDecoration(
          hintText: 'Cari kategori atau catatan...',
          hintStyle: TextStyle(
            color: muted,
            fontSize: 12,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: blue,
            size: 23,
          ),
          suffixIcon: keyword.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    setState(() => keyword = '');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    color: muted,
                  ),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(
              color: blue.withValues(alpha: 0.35),
              width: 1.3,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Row(
      children: [
        _filterButton('Semua', 'all'),
        const SizedBox(width: 8),
        _filterButton('Pemasukan', 'income'),
        const SizedBox(width: 8),
        _filterButton('Pengeluaran', 'expense'),
      ],
    );
  }

  Widget _filterButton(String title, String value) {
    final active = filterType == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => filterType = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            vertical: 13,
            horizontal: 3,
          ),
          decoration: BoxDecoration(
            color: active ? blue : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? blue
                  : const Color(0xFFE8EDFA),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: blue.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.white : muted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _transactionCard(TransactionModel item) {
    final isIncome = item.type == 'income';
    final color = isIncome
        ? const Color(0xFF15966E)
        : const Color(0xFFE36B52);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: const Color(0xFFEAF0FC),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8095C5).withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 51,
            height: 51,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isIncome
                  ? const Color(0xFFE5F8F1)
                  : const Color(0xFFFFEDE8),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Text(
              item.categoryIcon.isNotEmpty
                  ? item.categoryIcon
                  : '💰',
              style: const TextStyle(fontSize: 24),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.note?.isNotEmpty == true
                      ? item.note!
                      : 'Tanpa catatan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 10,
                      color: muted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      formatDate(item.transactionDate),
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${rupiah(item.amount)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
              SizedBox(
                height: 29,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: muted,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(transaction: item);
                    } else if (value == 'delete') {
                      _confirmDelete(item);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_rounded, size: 17),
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
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: Colors.red,
                          ),
                          SizedBox(width: 9),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEAF0FC),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(25),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.receipt_long_rounded,
              size: 37,
              color: blue,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm({TransactionModel? transaction}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionFormSheet(
        transaction: transaction,
      ),
    );
  }

  Future<void> _confirmDelete(TransactionModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text(
          'Transaksi ini akan dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await context.read<TransactionProvider>().deleteTransaction(
      transactionId: item.id!,
      userId: item.userId,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaksi berhasil dihapus'),
      ),
    );
  }
}

class TransactionFormSheet extends StatefulWidget {
  final TransactionModel? transaction;

  const TransactionFormSheet({
    super.key,
    this.transaction,
  });

  @override
  State<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final noteController = TextEditingController();

  String type = 'expense';
  int? categoryId;
  DateTime selectedDate = DateTime.now();
  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    final item = widget.transaction;

    if (item != null) {
      type = item.type;
      categoryId = item.categoryId;
      amountController.text = item.amount.toString();
      noteController.text = item.note ?? '';
      selectedDate =
          DateTime.tryParse(item.transactionDate) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context
        .watch<CategoryProvider>()
        .categories
        .where(
          (category) =>
              category.type == type && !category.isDeleted,
        )
        .toList();

    final selectedCategoryId =
        categories.any((category) => category.id == categoryId)
            ? categoryId
            : null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(26),
          ),
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.transaction == null
                      ? 'Tambah Transaksi'
                      : 'Edit Transaksi',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Jenis Transaksi'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _typeButton('Pemasukan', 'income'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _typeButton('Pengeluaran', 'expense'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Kategori'),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  key: ValueKey(
                    '$type-${selectedCategoryId ?? 'none'}',
                  ),
                  initialValue: selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Pilih kategori',
                  ),
                  items: categories.map((category) {
                    return DropdownMenuItem<int>(
                      value: category.id,
                      child: Text(
                        '${category.icon} ${category.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => categoryId = value);
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Pilih kategori terlebih dahulu';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                const Text('Nominal'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    prefixText: 'Rp ',
                    hintText: 'Contoh: 50000',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final amount = int.tryParse(
                      (value ?? '').trim(),
                    );

                    if (amount == null || amount <= 0) {
                      return 'Masukkan nominal yang valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                const Text('Catatan'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Tambahkan catatan (opsional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Tanggal Transaksi'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(
                    '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : _saveTransaction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3979F6),
                      foregroundColor: Colors.white,
                    ),
                    child: isSaving
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text('Simpan Transaksi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeButton(String label, String value) {
    final active = type == value;

    return OutlinedButton(
      onPressed: () {
        setState(() {
          type = value;
          categoryId = null;
        });
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: active
            ? const Color(0xFFE8F0FF)
            : Colors.white,
        foregroundColor: active
            ? const Color(0xFF3979F6)
            : Colors.grey,
        side: BorderSide(
          color: active
              ? const Color(0xFF3979F6)
              : Colors.black12,
        ),
      ),
      child: Text(label),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
    );

    if (date != null && mounted) {
      setState(() => selectedDate = date);
    }
  }

  Future<void> _saveTransaction() async {
    if (!formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final categoryProvider = context.read<CategoryProvider>();
    final transactionProvider = context.read<TransactionProvider>();

    final userId = authProvider.userId;
    if (userId == null) return;

    final matchingCategories = categoryProvider.categories.where(
      (item) =>
          item.id == categoryId &&
          item.type == type &&
          !item.isDeleted,
    );

    if (matchingCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori tidak ditemukan. Pilih kategori lain.'),
        ),
      );
      return;
    }

    final category = matchingCategories.first;

    setState(() => isSaving = true);

    try {
      final now = DateTime.now();

      final transaction = TransactionModel(
        id: widget.transaction?.id,
        userId: userId,
        categoryId: category.id,
        categoryName: category.name,
        categoryIcon: category.icon,
        type: type,
        amount: int.parse(amountController.text.trim()),
        note: noteController.text.trim(),
        transactionDate: selectedDate.toIso8601String(),
        createdAt:
            widget.transaction?.createdAt ?? now.toIso8601String(),
      );

      if (widget.transaction == null) {
        await transactionProvider.addTransaction(transaction);
      } else {
        await transactionProvider.updateTransaction(transaction);
      }

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.transaction == null
                ? 'Transaksi berhasil ditambahkan'
                : 'Transaksi berhasil diperbarui',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan transaksi: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }
}

class TransactionBackgroundPainter extends CustomPainter {
  const TransactionBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final circles = [
      _CircleData(
        Offset(size.width * 0.98, size.height * 0.08),
        115,
        const Color(0xFF3979F6),
        0.075,
      ),
      _CircleData(
        Offset(size.width * 0.02, size.height * 0.34),
        85,
        const Color(0xFFFFC96B),
        0.09,
      ),
      _CircleData(
        Offset(size.width * 0.96, size.height * 0.62),
        135,
        const Color(0xFF8D83F5),
        0.075,
      ),
      _CircleData(
        Offset(size.width * 0.12, size.height * 0.88),
        105,
        const Color(0xFF65CDB2),
        0.07,
      ),
    ];

    for (final circle in circles) {
      final paint = Paint()
        ..color = circle.color.withValues(alpha: circle.opacity);

      canvas.drawCircle(
        circle.center,
        circle.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant TransactionBackgroundPainter oldDelegate,
  ) {
    return false;
  }
}

class _CircleData {
  final Offset center;
  final double radius;
  final Color color;
  final double opacity;

  const _CircleData(
    this.center,
    this.radius,
    this.color,
    this.opacity,
  );
}
