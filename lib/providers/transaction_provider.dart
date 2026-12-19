import 'package:flutter/foundation.dart';
import 'package:moneynote/models/transaction_model.dart';
import 'package:moneynote/services/budget_alert_service.dart';
import 'package:moneynote/services/notification_service.dart';
import 'package:moneynote/services/transaction_service.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionService _service = TransactionService();

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  String? _errorMessage;

  String? _selectedType;
  int? _selectedCategoryId;
  String? _selectedMonth;
  String _keyword = '';

  double _totalIncome = 0;
  double _totalExpense = 0;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get selectedType => _selectedType;
  int? get selectedCategoryId => _selectedCategoryId;
  String? get selectedMonth => _selectedMonth;
  String get keyword => _keyword;

  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get balance => _totalIncome - _totalExpense;

  Future<void> loadTransactions(
    String userId, {
    String? type,
    int? categoryId,
    String? month,
    String? keyword,
  }) async {
    _isLoading = true;
    _errorMessage = null;

    _selectedType = type;
    _selectedCategoryId = categoryId;
    _selectedMonth = month;
    _keyword = keyword ?? '';

    notifyListeners();

    try {
      _transactions = await _service.getTransactions(
        userId,
        type: type,
        categoryId: categoryId,
        month: month,
        keyword: keyword,
      );

      _totalIncome = (await _service.getTotalByType(
        userId: userId,
        type: 'income',
        month: month,
      )).toDouble();

      _totalExpense = (await _service.getTotalByType(
        userId: userId,
        type: 'expense',
        month: month,
      )).toDouble();
    } catch (e) {
      _errorMessage = 'Gagal memuat transaksi: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    try {
      await _service.addTransaction(transaction);

      await loadTransactions(transaction.userId);
      await _afterChange(transaction.userId, [transaction]);
    } catch (e) {
      _errorMessage = 'Gagal menambahkan transaksi: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    try {
      final previous = transaction.id == null
          ? null
          : await _service.getTransactionById(
              transactionId: transaction.id!,
              userId: transaction.userId,
            );

      await _service.updateTransaction(transaction);

      await loadTransactions(transaction.userId);
      await _afterChange(transaction.userId, [
        transaction,
        ?previous,
      ]);
    } catch (e) {
      _errorMessage = 'Gagal mengubah transaksi: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteTransaction({
    required int transactionId,
    required String userId,
  }) async {
    try {
      final previous = await _service.getTransactionById(
        transactionId: transactionId,
        userId: userId,
      );

      await _service.deleteTransaction(
        transactionId: transactionId,
        userId: userId,
      );

      await loadTransactions(userId);
      await _afterChange(userId, [
        ?previous,
      ]);
    } catch (e) {
      _errorMessage = 'Gagal menghapus transaksi: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _afterChange(
    String userId,
    List<TransactionModel> changed,
  ) async {
    try {
      final checked = <String>{};

      for (final item in changed) {
        if (item.type != 'expense') continue;

        final month = BudgetAlertService.monthOf(item.transactionDate);
        if (month == null || item.categoryId == null) continue;

        if (!checked.add('${item.categoryId}|$month')) continue;

        await BudgetAlertService.instance.evaluate(
          userId: userId,
          categoryId: item.categoryId,
          month: month,
        );
      }

      await NotificationService.instance.syncSchedules(userId);
    } catch (_) {
      // Abaikan: notifikasi bersifat tambahan.
    }
  }

  Future<void> searchTransactions(String userId, String keyword) async {
    await loadTransactions(
      userId,
      type: _selectedType,
      categoryId: _selectedCategoryId,
      month: _selectedMonth,
      keyword: keyword,
    );
  }

  Future<void> filterTransactions(
    String userId, {
    String? type,
    int? categoryId,
    String? month,
  }) async {
    await loadTransactions(
      userId,
      type: type,
      categoryId: categoryId,
      month: month,
      keyword: _keyword,
    );
  }

  void clearFilters() {
    _selectedType = null;
    _selectedCategoryId = null;
    _selectedMonth = null;
    _keyword = '';

    notifyListeners();
  }
}
