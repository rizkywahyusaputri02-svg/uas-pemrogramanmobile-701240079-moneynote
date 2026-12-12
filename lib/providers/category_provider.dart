import 'package:flutter/foundation.dart' hide Category;
import 'package:moneynote/models/category.dart';
import 'package:moneynote/services/category_service.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryService _service = CategoryService();

  List<Category> _categories = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Category> get expenseCategories {
    return _categories
        .where((item) => item.type == 'expense')
        .toList();
  }

  List<Category> get incomeCategories {
    return _categories
        .where((item) => item.type == 'income')
        .toList();
  }

  Future<void> loadCategories(
    String userId, {
    String? type,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.ensureDefaultCategories(userId);

      _categories = await _service.getCategories(
        userId,
        type: type,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat kategori: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCategory(Category category) async {
    try {
      await _service.addCategory(category);
      await loadCategories(category.userId);
    } catch (e) {
      _errorMessage = 'Gagal menambahkan kategori: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateCategory(Category category) async {
    try {
      await _service.updateCategory(category);
      await loadCategories(category.userId);
    } catch (e) {
      _errorMessage = 'Gagal mengubah kategori: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteCategory({
    required int categoryId,
    required String userId,
  }) async {
    try {
      await _service.deleteCategory(
        categoryId: categoryId,
        userId: userId,
      );

      await loadCategories(userId);
    } catch (e) {
      _errorMessage = 'Gagal menghapus kategori: $e';
      notifyListeners();
      rethrow;
    }
  }
}
