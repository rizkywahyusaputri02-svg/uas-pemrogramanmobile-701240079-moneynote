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

  String filterType = 'all';
  String keyword = '';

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
    final digits = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return 'Rp$buffer';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final userId = context.watch<AuthProvider>().userId;

    final transactions = provider.transactions.where((item) {
      final matchesType =
          filterType == 'all' || item.type == filterType;

      final matchesKeyword =
          item.categoryName.toLowerCase().contains(keyword.toLowerCase()) ||
          (item.note ?? '').toLowerCase().contains(keyword.toLowerCase());

      return matchesType && matchesKeyword;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F6FF),
        elevation: 0,
        title: Text(
          'Transaksi',
          style: TextStyle(
            color: darkBlue,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        onPressed: userId == null ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (userId != null) {
            await context.read<TransactionProvider>()
                .loadTransactions(userId);
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildSummary(provider.totalIncome, provider.totalExpense),
            const SizedBox(height: 22),

            TextField(
              onChanged: (value) {
                setState(() => keyword = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari transaksi...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                _filterButton('Semua', 'all'),
                const SizedBox(width: 8),
                _filterButton('Pemasukan', 'income'),
                const SizedBox(width: 8),
                _filterButton('Pengeluaran', 'expense'),
              ],
            ),

            const SizedBox(height: 22),

            Text(
              'Riwayat Transaksi',
              style: TextStyle(
                color: darkBlue,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 12),

            if (provider.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (provider.errorMessage != null)
              _emptyMessage(provider.errorMessage!)
            else if (transactions.isEmpty)
              _emptyMessage('Belum ada transaksi. Yuk, catat transaksi pertamamu!')
            else
              ...transactions.map(_transactionCard),

            const SizedBox(height: 90),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(double income, double expense) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3979F6), Color(0xFF635BEB)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selisih Pemasukan dan Pengeluaran',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            rupiah((income - expense).toInt()),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  'Pemasukan',
                  income,
                  Icons.south_west_rounded,
                ),
              ),
              Expanded(
                child: _summaryItem(
                  'Pengeluaran',
                  expense,
                  Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String title, double amount, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 19),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  )),
              const SizedBox(height: 4),
              FittedBox(
                alignment: Alignment.centerLeft,
                child: Text(
                  rupiah(amount.toInt()),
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
    );
  }

  Widget _filterButton(String title, String value) {
    final active = filterType == value;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => filterType = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? blue : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: active ? Colors.white : muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _transactionCard(TransactionModel item) {
    final isIncome = item.type == 'income';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isIncome
                  ? const Color(0xFFE5F8F1)
                  : const Color(0xFFFFEDE8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              item.categoryIcon.isNotEmpty ? item.categoryIcon : '💰',
              style: const TextStyle(fontSize: 21),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoryName,
                  style: TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.note?.isNotEmpty == true
                      ? item.note!
                      : item.transactionDate,
                  style: TextStyle(color: muted, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${rupiah(item.amount)}',
                style: TextStyle(
                  color: isIncome
                      ? const Color(0xFF15966E)
                      : const Color(0xFFE36B52),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_horiz, color: muted),
                onSelected: (value) {
                  if (value == 'edit') _openForm(transaction: item);
                  if (value == 'delete') _confirmDelete(item);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_rounded, size: 42, color: muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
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
      builder: (_) => TransactionFormSheet(transaction: transaction),
    );
  }

  Future<void> _confirmDelete(TransactionModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi ini akan dihapus secara permanen.'),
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

    if (confirm == true && mounted) {
      await context.read<TransactionProvider>().deleteTransaction(
        transactionId: item.id!,
        userId: item.userId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaksi berhasil dihapus')),
        );
      }
    }
  }
}

class TransactionFormSheet extends StatefulWidget {
  final TransactionModel? transaction;

  const TransactionFormSheet({super.key, this.transaction});

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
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
      selectedDate = DateTime.tryParse(item.transactionDate) ?? DateTime.now();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories
        .where((category) => category.type == type && !category.isDeleted)
        .toList();

    if (categoryId != null &&
        !categories.any((category) => category.id == categoryId)) {
      categoryId = null;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                  initialValue: categoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Pilih kategori',
                  ),
                  items: categories.map((category) {
                    return DropdownMenuItem<int>(
                      value: category.id,
                      child: Text('${category.icon} ${category.name}'),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => categoryId = value),
                  validator: (value) =>
                      value == null ? 'Pilih kategori terlebih dahulu' : null,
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
                    final amount = int.tryParse(value ?? '');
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
                        ? const CircularProgressIndicator(color: Colors.white)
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
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() => selectedDate = date);
    }
  }

  Future<void> _saveTransaction() async {
    if (!formKey.currentState!.validate()) return;

    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final category = context.read<CategoryProvider>().categories
        .where((item) => item.id == categoryId)
        .firstOrNull;

    if (category == null) return;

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
        amount: int.parse(amountController.text),
        note: noteController.text.trim(),
        transactionDate: selectedDate.toIso8601String(),
        createdAt: widget.transaction?.createdAt ?? now.toIso8601String(),
      );

      if (widget.transaction == null) {
        await context.read<TransactionProvider>()
            .addTransaction(transaction);
      } else {
        await context.read<TransactionProvider>()
            .updateTransaction(transaction);
      }

      if (mounted) {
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
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }
}
