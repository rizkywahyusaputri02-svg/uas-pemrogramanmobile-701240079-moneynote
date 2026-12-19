
class Budget {
  final int? id;
  final String userId;
  final int categoryId;
  final String categoryName;
  final int amount;
  final String month;
  final String createdAt;
  final String note;

  const Budget({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.month,
    required this.createdAt,
    this.note = '',
  });

  // Mengubah data SQLite menjadi objek Budget.
  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as int?,
      userId: map['user_id'] as String,
      categoryId: map['category_id'] as int,
      categoryName: map['category_name'] as String,
      amount: map['amount'] as int,
      month: map['month'] as String,
      createdAt: map['created_at'] as String,
      note: map['note'] as String? ?? '',
    );
  }

  // Mengubah objek Budget menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'category_name': categoryName,
      'amount': amount,
      'month': month,
      'created_at': createdAt,
      'note': note,
    };
  }

  // Membuat salinan anggaran dengan perubahan tertentu.
  Budget copyWith({
    int? categoryId,
    String? categoryName,
    int? amount,
    String? month,
    String? note,
  }) {
    return Budget(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      createdAt: createdAt,
      note: note ?? this.note,
    );
  }
}
