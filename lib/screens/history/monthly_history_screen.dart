import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';

class MonthlyHistoryScreen extends StatefulWidget {
  final bool showBudgets;

  const MonthlyHistoryScreen({
    super.key,
    required this.showBudgets,
  });

  @override
  State<MonthlyHistoryScreen> createState() =>
      _MonthlyHistoryScreenState();
}

class _MonthlyHistoryScreenState extends State<MonthlyHistoryScreen> {
  static const Color blue = Color(0xFF3979F6);
  static const Color darkBlue = Color(0xFF17264A);
  static const Color background = Color(0xFFF3F6FF);
  static const Color muted = Color(0xFF8995AE);

  late DateTime _selectedMonth;

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _budgets = [];

  int _income = 0;
  int _expense = 0;

  String get _monthKey =>
      '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';

  String get _monthLabel {
    const months = [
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

    return '${months[_selectedMonth.month - 1]} ${_selectedMonth.year}';
  }

  @override
  void initState() {
    super.initState();

    _selectedMonth = DateTime(
      DateTime.now().year,
      DateTime.now().month,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  String _rupiah(num value) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    ).format(value);
  }

  Future<void> _loadData() async {
    final userId = context.read<AuthProvider>().userId;

    if (userId == null || userId.isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Sesi pengguna tidak ditemukan.';
      });

      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final db = await DatabaseHelper.instance.database;

      if (widget.showBudgets) {
        final rows = await db.query(
          'budgets',
          where: 'user_id = ? AND month = ?',
          whereArgs: [userId, _monthKey],
          orderBy: 'category_name COLLATE NOCASE ASC',
        );

        final loaded = <Map<String, dynamic>>[];

        for (final budget in rows) {
          final spentRows = await db.rawQuery(
            '''
            SELECT COALESCE(SUM(amount), 0) AS total
            FROM transactions
            WHERE user_id = ?
              AND category_id = ?
              AND type = 'expense'
              AND strftime('%Y-%m', transaction_date) = ?
            ''',
            [
              userId,
              budget['category_id'],
              _monthKey,
            ],
          );

          final spent =
              (spentRows.first['total'] as num?)?.toInt() ?? 0;

          loaded.add({
            ...budget,
            'spent': spent,
          });
        }

        if (!mounted) return;

        setState(() {
          _budgets = loaded;
          _loading = false;
        });
      } else {
        final rows = await db.query(
          'transactions',
          where: '''
            user_id = ?
            AND strftime('%Y-%m', transaction_date) = ?
          ''',
          whereArgs: [
            userId,
            _monthKey,
          ],
          orderBy: 'transaction_date DESC, id DESC',
        );

        int income = 0;
        int expense = 0;

        for (final row in rows) {
          final amount = (row['amount'] as num).toInt();

          if (row['type'] == 'income') {
            income += amount;
          }

          if (row['type'] == 'expense') {
            expense += amount;
          }
        }

        if (!mounted) return;

        setState(() {
          _transactions = rows;
          _income = income;
          _expense = expense;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Gagal memuat riwayat: $e';
      });
    }
  }

  void _changeMonth(int difference) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + difference,
      );
    });

    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.showBudgets
        ? 'Riwayat Anggaran'
        : 'Riwayat Transaksi';

    return Container(
      color: background,
      child: Stack(
        children: [
          Positioned(
            top: -45,
            right: -35,
            child: _circle(
              150,
              const Color(0xFFE0EAFF),
            ),
          ),
          Positioned(
            bottom: 20,
            left: -55,
            child: _circle(
              130,
              const Color(0xFFE7F0FF),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1050,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    22,
                    22,
                    36,
                  ),
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: darkBlue,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.showBudgets
                          ? 'Pantau penggunaan anggaran pada bulan sebelumnya.'
                          : 'Telusuri seluruh pemasukan dan pengeluaran berdasarkan bulan.',
                      style: const TextStyle(
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _monthSelector(),
                    const SizedBox(height: 18),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(45),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_error != null)
                      _messageCard(
                        _error!,
                        isError: true,
                      )
                    else if (widget.showBudgets)
                      _buildBudgetHistory()
                    else
                      _buildTransactionHistory(),
                  ],
                ),
              ),
            ),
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

  Widget _monthSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          IconButton(
            onPressed: () => _changeMonth(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: blue,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'BULAN YANG DILIHAT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: muted,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _monthLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: darkBlue,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              final current = DateTime.now();

              if (_selectedMonth.year < current.year ||
                  (_selectedMonth.year == current.year &&
                      _selectedMonth.month < current.month)) {
                _changeMonth(1);
              }
            },
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Pemasukan',
                _income,
                Icons.south_west_rounded,
                const Color(0xFF20A779),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryCard(
                'Pengeluaran',
                _expense,
                Icons.north_east_rounded,
                const Color(0xFFEF6B75),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: const Color(0xFFE7EEFF),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selisih bulan ini',
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _rupiah(_income - _expense),
                style: const TextStyle(
                  color: darkBlue,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Daftar Transaksi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: darkBlue,
          ),
        ),
        const SizedBox(height: 10),
        if (_transactions.isEmpty)
          _messageCard(
            'Belum ada transaksi pada bulan $_monthLabel.',
          )
        else
          ..._transactions.map(_transactionTile),
      ],
    );
  }

  Widget _summaryCard(
    String label,
    int amount,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _rupiah(amount),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _transactionTile(Map<String, dynamic> item) {
    final isIncome = item['type'] == 'income';

    final rawDate =
        item['transaction_date']?.toString() ?? '';

    final date = DateTime.tryParse(rawDate);

    final dateText = date == null
        ? rawDate
        : DateFormat('dd-MM-yyyy').format(date);

    final note = item['note']?.toString().trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              item['category_icon']?.toString() ?? '💰',
              style: const TextStyle(fontSize: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['category_name']?.toString() ??
                      'Transaksi',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  note.isEmpty ? dateText : note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: muted,
                  ),
                ),
                if (note.isNotEmpty)
                  Text(
                    dateText,
                    style: const TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isIncome ? '+' : '-'}${_rupiah((item['amount'] as num).toInt())}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isIncome
                  ? const Color(0xFF20A779)
                  : const Color(0xFFEF6B75),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetHistory() {
    if (_budgets.isEmpty) {
      return _messageCard(
        'Belum ada anggaran yang dibuat pada bulan $_monthLabel.',
      );
    }

    final totalBudget = _budgets.fold<int>(
      0,
      (sum, item) => sum + (item['amount'] as num).toInt(),
    );

    final totalSpent = _budgets.fold<int>(
      0,
      (sum, item) => sum + (item['spent'] as num).toInt(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ringkasan Anggaran',
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _summaryLine(
                'Total anggaran',
                totalBudget,
                darkBlue,
              ),
              const SizedBox(height: 8),
              _summaryLine(
                'Total terpakai',
                totalSpent,
                const Color(0xFFEF6B75),
              ),
              const Divider(height: 22),
              _summaryLine(
                'Sisa anggaran',
                totalBudget - totalSpent,
                totalBudget >= totalSpent
                    ? const Color(0xFF20A779)
                    : const Color(0xFFEF6B75),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Anggaran per Kategori',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: darkBlue,
          ),
        ),
        const SizedBox(height: 10),
        ..._budgets.map(_budgetTile),
      ],
    );
  }

  Widget _summaryLine(
    String label,
    int value,
    Color color,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: muted),
        ),
        Text(
          _rupiah(value),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _budgetTile(Map<String, dynamic> item) {
    final amount = (item['amount'] as num).toInt();
    final spent = (item['spent'] as num).toInt();

    final ratio = amount <= 0 ? 0.0 : spent / amount;
    final progress = ratio.clamp(0.0, 1.0).toDouble();

    final over = spent > amount;

    final color = over
        ? const Color(0xFFEF6B75)
        : ratio >= 0.8
            ? const Color(0xFFF0A33A)
            : blue;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item['category_name']?.toString() ??
                      'Kategori',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: darkBlue,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFEDF1FA),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terpakai ${_rupiah(spent)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
              Text(
                'Dari ${_rupiah(amount)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
            ],
          ),
          if (over)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Anggaran terlampaui',
                style: TextStyle(
                  color: Color(0xFFEF6B75),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (ratio >= 0.8)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Penggunaan anggaran sudah mencapai 80%',
                style: TextStyle(
                  color: Color(0xFFF0A33A),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _messageCard(
    String message, {
    bool isError = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.info_outline_rounded,
            color: isError ? Colors.redAccent : blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}
