import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final Color blue = const Color(0xFF3979F6);
  final Color darkBlue = const Color(0xFF17264A);
  final Color muted = const Color(0xFF8995AE);

  DateTime selectedMonth = DateTime.now();

  final List<Color> chartColors = const [
    Color(0xFF3979F6),
    Color(0xFF39BD9A),
    Color(0xFFF2A33A),
    Color(0xFF9A83E8),
    Color(0xFFE98A72),
    Color(0xFF48A9C5),
    Color(0xFFDA78A7),
  ];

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

  String get monthKey =>
      '${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}';

  String get monthLabel {
    const months = [
      'Januari', 'Februari', 'Maret', 'April',
      'Mei', 'Juni', 'Juli', 'Agustus',
      'September', 'Oktober', 'November', 'Desember',
    ];

    return '${months[selectedMonth.month - 1]} ${selectedMonth.year}';
  }

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  String _shortMonth(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    return months[date.month - 1];
  }

  DateTime? _transactionDate(dynamic item) {
    return DateTime.tryParse(item.transactionDate.toString());
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    await context.read<TransactionProvider>().loadTransactions(userId);
  }

  void _changeMonth(int difference) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + difference,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final allTransactions = provider.transactions;

    final transactions = allTransactions.where((item) {
      final date = _transactionDate(item);
      return date != null && _monthKey(date) == monthKey;
    }).toList();

    final incomeTransactions =
        transactions.where((item) => item.type == 'income').toList();

    final expenseTransactions =
        transactions.where((item) => item.type == 'expense').toList();

    final income = incomeTransactions.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );

    final expense = expenseTransactions.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );

    final difference = income - expense;

    final categoryTotals = <String, int>{};
    final categoryIcons = <String, String>{};

    for (final item in expenseTransactions) {
      categoryTotals[item.categoryName] =
          (categoryTotals[item.categoryName] ?? 0) + item.amount;
      categoryIcons[item.categoryName] = item.categoryIcon;
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final monthlyData = List.generate(3, (index) {
      final date = DateTime(
        selectedMonth.year,
        selectedMonth.month - (2 - index),
      );

      final key = _monthKey(date);

      final monthTransactions = allTransactions.where((item) {
        final transactionDate = _transactionDate(item);
        return transactionDate != null &&
            _monthKey(transactionDate) == key;
      });

      final monthlyIncome = monthTransactions
          .where((item) => item.type == 'income')
          .fold<int>(0, (sum, item) => sum + item.amount);

      final monthlyExpense = monthTransactions
          .where((item) => item.type == 'expense')
          .fold<int>(0, (sum, item) => sum + item.amount);

      return _MonthlyData(
        label: _shortMonth(date),
        income: monthlyIncome,
        expense: monthlyExpense,
      );
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F6FF),
        elevation: 0,
        title: Text(
          'Statistik',
          style: TextStyle(
            color: darkBlue,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: StatisticsBackgroundPainter(),
              ),
            ),
          ),
          RefreshIndicator(
            color: Color(0xFF3979F6),
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 35),
              children: [
                _buildMonthPicker(),
                const SizedBox(height: 22),

                if (provider.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else ...[
                  _buildCategorySection(
                    sortedCategories,
                    categoryIcons,
                    expense,
                  ),
                  const SizedBox(height: 20),

                  _buildMonthlyChart(monthlyData),
                  const SizedBox(height: 20),

                  _buildMainSummary(income, expense, difference),
                  const SizedBox(height: 20),

                  _buildActivitySection(
                    transactions.length,
                    incomeTransactions.length,
                    expenseTransactions.length,
                  ),
                  const SizedBox(height: 20),

                  _buildRecentTransactions(transactions),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // PEMILIH BULAN

  Widget _buildMonthPicker() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7EDFA)),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => _changeMonth(-1),
            icon: Icon(Icons.chevron_left_rounded, color: blue),
          ),
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: blue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                monthLabel,
                style: TextStyle(
                  color: darkBlue,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () => _changeMonth(1),
            icon: Icon(Icons.chevron_right_rounded, color: blue),
          ),
        ],
      ),
    );
  }

  // PENGELUARAN PER KATEGORI

  Widget _buildCategorySection(
    List<MapEntry<String, int>> categories,
    Map<String, String> icons,
    int totalExpense,
  ) {
    final colors = List.generate(
      categories.length,
      (index) => chartColors[index % chartColors.length],
    );

    Widget categoryList() {
      if (categories.isEmpty || totalExpense == 0) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: Column(
            children: [
              const Text('🐱', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                'Belum ada pengeluaran',
                style: TextStyle(
                  color: darkBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Pengeluaranmu akan muncul di sini.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        );
      }

      return Column(
        children: List.generate(categories.length, (index) {
          final item = categories[index];
          final color = colors[index];
          final percentage = item.value / totalExpense * 100;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEDF1FC)),
            ),
            child: Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    icons[item.key]?.isNotEmpty == true
                        ? icons[item.key]!
                        : '💰',
                    style: const TextStyle(fontSize: 21),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.key,
                        style: TextStyle(
                          color: darkBlue,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: (percentage / 100).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: const Color(0xFFE5EAF6),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rupiah(item.value),
                      style: TextStyle(
                        color: darkBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      );
    }

    Widget donutChart(double size) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: blue.withValues(alpha: 0.10),
              blurRadius: 25,
              spreadRadius: 3,
            ),
          ],
        ),
        child: CustomPaint(
          painter: _CategoryChartPainter(
            values: categories.map((item) => item.value.toDouble()).toList(),
            colors: colors,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TOTAL',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      rupiah(totalExpense),
                      style: TextStyle(
                        color: darkBlue,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Pengeluaran',
                  style: TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 750;

        return Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: const Color(0xFFE8EEFC)),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: 0.07),
                blurRadius: 22,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.pie_chart_rounded,
                      color: blue,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran per Kategori',
                          style: TextStyle(
                            color: darkBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rincian penggunaan uang bulan ini',
                          style: TextStyle(color: muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${categories.length} kategori',
                      style: TextStyle(
                        color: blue,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              if (categories.isEmpty || totalExpense == 0)
                categoryList()
              else if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F9FF),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Center(child: donutChart(255)),
                      ),
                    ),
                    const SizedBox(width: 25),
                    Expanded(
                      flex: 6,
                      child: categoryList(),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F9FF),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Center(child: donutChart(225)),
                    ),
                    const SizedBox(height: 22),
                    categoryList(),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  // GRAFIK PEMASUKAN DAN PENGELUARAN 3 BULAN

  Widget _buildMonthlyChart(List<_MonthlyData> data) {
    final maximum = data.fold<int>(
      0,
      (maxValue, item) {
        final itemMax =
            item.income > item.expense ? item.income : item.expense;
        return itemMax > maxValue ? itemMax : maxValue;
      },
    );

    final totalIncome = data.fold<int>(
      0,
      (sum, item) => sum + item.income,
    );

    final totalExpense = data.fold<int>(
      0,
      (sum, item) => sum + item.expense,
    );

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: const Color(0xFFE8EEFC)),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.07),
            blurRadius: 22,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: blue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pemasukan vs Pengeluaran',
                      style: TextStyle(
                        color: darkBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Perbandingan keuangan selama 3 bulan',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          Row(
            children: [
              _legend(const Color(0xFF3979F6), 'Pemasukan'),
              const SizedBox(width: 20),
              _legend(const Color(0xFFFF9B80), 'Pengeluaran'),
            ],
          ),
          const SizedBox(height: 20),

          if (maximum == 0)
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.insert_chart_outlined_rounded,
                    color: blue.withValues(alpha: 0.6),
                    size: 45,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada data transaksi',
                    style: TextStyle(
                      color: darkBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Grafik akan muncul setelah transaksi dicatat.',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            )
          else
            Container(
              height: 290,
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(4, (index) {
                            return Container(
                              height: 1,
                              color: const Color(0xFFE3E9F5),
                            );
                          }),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: data.map((item) {
                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _bar(
                                          item.income,
                                          maximum,
                                          const Color(0xFF3979F6),
                                        ),
                                        const SizedBox(width: 9),
                                        _bar(
                                          item.expense,
                                          maximum,
                                          const Color(0xFFFF9B80),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      color: darkBlue,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _chartTotalCard(
                  'Total Pemasukan',
                  totalIncome,
                  const Color(0xFFE8F6FF),
                  const Color(0xFF3979F6),
                  Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _chartTotalCard(
                  'Total Pengeluaran',
                  totalExpense,
                  const Color(0xFFFFF0EC),
                  const Color(0xFFE98A72),
                  Icons.north_east_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Divider(color: const Color(0xFFE8EEFC), height: 1),
          const SizedBox(height: 15),

          Text(
            'Rincian per Bulan',
            style: TextStyle(
              color: darkBlue,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),

          ...data.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          color: blue,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.label,
                          style: TextStyle(
                            color: darkBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '+${rupiah(item.income)}',
                        style: const TextStyle(
                          color: Color(0xFF238E70),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '-${rupiah(item.expense)}',
                        style: const TextStyle(
                          color: Color(0xFFE07860),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _chartTotalCard(
    String title,
    int amount,
    Color background,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              color: muted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              rupiah(amount),
              style: TextStyle(
                color: darkBlue,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(int amount, int maximum, Color color) {
    final ratio = maximum <= 0 ? 0.0 : amount / maximum;

    return Tooltip(
      message: rupiah(amount),
      child: Container(
        width: 25,
        height: (ratio * 175).clamp(4.0, 175.0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color,
              color.withValues(alpha: 0.65),
            ],
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(9),
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.16),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            color: muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // RINGKASAN KEUANGAN

  Widget _buildMainSummary(int income, int expense, int difference) {
    final isPositive = difference >= 0;

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3979F6),
            Color(0xFF635BEB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -45,
            top: -60,
            child: _circle(150, Colors.white.withValues(alpha: 0.10)),
          ),
          Positioned(
            right: 55,
            bottom: -90,
            child: _circle(120, Colors.white.withValues(alpha: 0.08)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Ringkasan Keuangan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Selisih Bulan Ini',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  rupiah(difference),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                isPositive
                    ? 'Pemasukan lebih besar dari pengeluaran'
                    : 'Pengeluaran lebih besar dari pemasukan',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 23),
              Row(
                children: [
                  Expanded(
                    child: _summaryItem(
                      'Pemasukan',
                      income,
                      Icons.south_west_rounded,
                      const Color(0xFFB8F3DD),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryItem(
                      'Pengeluaran',
                      expense,
                      Icons.north_east_rounded,
                      const Color(0xFFFFD5C9),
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
    int amount,
    IconData icon,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 21),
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
                    rupiah(amount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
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

  // AKTIVITAS BULAN INI

  Widget _buildActivitySection(int total, int income, int expense) {
    return Row(
      children: [
        Expanded(
          child: _activityCard(
            Icons.receipt_long_rounded,
            '$total',
            'Total Transaksi',
            const Color(0xFFE8F0FF),
            blue,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _activityCard(
            Icons.south_west_rounded,
            '$income',
            'Pemasukan',
            const Color(0xFFE5F8F1),
            const Color(0xFF35B995),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _activityCard(
            Icons.north_east_rounded,
            '$expense',
            'Pengeluaran',
            const Color(0xFFFFEEE8),
            const Color(0xFFE98A72),
          ),
        ),
      ],
    );
  }

  Widget _activityCard(
    IconData icon,
    String value,
    String label,
    Color bg,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 17,
        horizontal: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: color.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: TextStyle(
              color: darkBlue,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 9),
          ),
        ],
      ),
    );
  }

  // TRANSAKSI TERBARU

  Widget _buildRecentTransactions(List transactions) {
    final recent = transactions.take(5).toList();

    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: blue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Text(
                'Aktivitas Terbaru',
                style: TextStyle(
                  color: darkBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'Belum ada transaksi pada bulan ini.',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ),
            )
          else
            ...recent.map((item) {
              final isIncome = item.type == 'income';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isIncome
                            ? const Color(0xFFE5F8F1)
                            : const Color(0xFFFFEEE8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        item.categoryIcon.isNotEmpty
                            ? item.categoryIcon
                            : '💰',
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    const SizedBox(width: 11),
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
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.categoryName,
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${isIncome ? '+' : '-'}${rupiah(item.amount)}',
                      style: TextStyle(
                        color: isIncome
                            ? const Color(0xFF15966E)
                            : const Color(0xFFE36B52),
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _whiteCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: const Color(0xFFE8EEFC),
        ),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MonthlyData {
  final String label;
  final int income;
  final int expense;

  const _MonthlyData({
    required this.label,
    required this.income,
    required this.expense,
  });
}

class _CategoryChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  _CategoryChartPainter({
    required this.values,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || colors.isEmpty) return;

    final total = values.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final backgroundPaint = Paint()
      ..color = const Color(0xFFEAF0FC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24;

    canvas.drawCircle(center, radius, backgroundPaint);

    double startAngle = -1.5708;

    for (int i = 0; i < values.length; i++) {
      final sweepAngle = (values[i] / total) * 6.28318;

      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors;
  }
}

class StatisticsBackgroundPainter extends CustomPainter {
  const StatisticsBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final circles = [
      _StatisticsCircle(
        Offset(size.width * 0.98, size.height * 0.08),
        125,
        const Color(0xFF3979F6),
        0.055,
      ),
      _StatisticsCircle(
        Offset(size.width * 0.02, size.height * 0.38),
        90,
        const Color(0xFFFFC96B),
        0.065,
      ),
      _StatisticsCircle(
        Offset(size.width * 0.96, size.height * 0.70),
        140,
        const Color(0xFF8D83F5),
        0.055,
      ),
      _StatisticsCircle(
        Offset(size.width * 0.10, size.height * 0.92),
        105,
        const Color(0xFF65CDB2),
        0.055,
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
    covariant StatisticsBackgroundPainter oldDelegate,
  ) {
    return false;
  }
}

class _StatisticsCircle {
  final Offset center;
  final double radius;
  final Color color;
  final double opacity;

  const _StatisticsCircle(
    this.center,
    this.radius,
    this.color,
    this.opacity,
  );
}
