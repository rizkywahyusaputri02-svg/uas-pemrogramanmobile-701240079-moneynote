import 'package:flutter/foundation.dart';
import 'package:moneynote/models/budget.dart';
import 'package:moneynote/services/budget_alert_service.dart';
import 'package:moneynote/services/budget_service.dart';

class BudgetProvider extends ChangeNotifier {
  final BudgetService _service = BudgetService();

  List<Budget> _budgets = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedMonth;

  List<Budget> get budgets => _budgets;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedMonth => _selectedMonth;

  Future<void> loadBudgets(
    String userId,
    String month,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    _selectedMonth = month;
    notifyListeners();

    try {
      _budgets = await _service.getBudgets(
        userId: userId,
        month: month,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat anggaran: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addBudget({
    required Budget budget,
  }) async {
    try {
      await _service.addBudget(budget);

      await loadBudgets(
        budget.userId,
        budget.month,
      );

      await BudgetAlertService.instance.evaluate(
        userId: budget.userId,
        categoryId: budget.categoryId,
        month: budget.month,
      );
    } catch (e) {
      _errorMessage = 'Gagal menambahkan anggaran: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateBudget({
    required Budget budget,
  }) async {
    try {
      final previous = budget.id == null
          ? null
          : await _service.getBudgetById(
              budgetId: budget.id!,
              userId: budget.userId,
            );

      await _service.updateBudget(budget);

      // Nominal, kategori, atau bulan berubah berarti kondisi baru: catatan
      // notifikasi lama dihapus supaya anggaran dinilai ulang.
      if (previous != null &&
          (previous.amount != budget.amount ||
              previous.categoryId != budget.categoryId ||
              previous.month != budget.month)) {
        await BudgetAlertService.instance.clearLog(
          userId: budget.userId,
          budgetId: previous.id!,
        );
      }

      await loadBudgets(
        budget.userId,
        budget.month,
      );

      await BudgetAlertService.instance.evaluate(
        userId: budget.userId,
        categoryId: budget.categoryId,
        month: budget.month,
      );
    } catch (e) {
      _errorMessage = 'Gagal mengubah anggaran: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteBudget({
    required int budgetId,
    required String userId,
  }) async {
    try {
      await _service.deleteBudget(
        budgetId: budgetId,
        userId: userId,
      );

      await BudgetAlertService.instance.clearLog(
        userId: userId,
        budgetId: budgetId,
      );

      if (_selectedMonth != null) {
        await loadBudgets(
          userId,
          _selectedMonth!,
        );
      }
    } catch (e) {
      _errorMessage = 'Gagal menghapus anggaran: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<double> getSpentAmount({
    required String userId,
    required int categoryId,
    required String month,
  }) async {
    final amount = await _service.getSpentAmount(
      userId: userId,
      categoryId: categoryId,
      month: month,
    );

    return amount.toDouble();
  }

  Future<double> getUsagePercentage({
    required String userId,
    required int categoryId,
    required String month,
    required double budgetAmount,
  }) async {
    if (budgetAmount <= 0) return 0;

    final spent = await getSpentAmount(
      userId: userId,
      categoryId: categoryId,
      month: month,
    );

    return spent / budgetAmount;
  }

  Future<bool> isBudgetWarning({
    required String userId,
    required int categoryId,
    required String month,
    required double budgetAmount,
  }) async {
    final percentage = await getUsagePercentage(
      userId: userId,
      categoryId: categoryId,
      month: month,
      budgetAmount: budgetAmount,
    );

    return percentage >= 0.8 && percentage <= 1.0;
  }

  Future<bool> isOverBudget({
    required String userId,
    required int categoryId,
    required String month,
    required double budgetAmount,
  }) async {
    final spent = await getSpentAmount(
      userId: userId,
      categoryId: categoryId,
      month: month,
    );

    return spent > budgetAmount;
  }
}
