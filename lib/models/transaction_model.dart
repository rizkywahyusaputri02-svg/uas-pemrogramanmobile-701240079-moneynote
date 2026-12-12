class TransactionModel {
  final int? id;
  final String userId;
  final int? categoryId;
  final String categoryName;
  final String categoryIcon;
  final String type;
  final int amount;
  final String? note;
  final String transactionDate;
  final String createdAt;

  const TransactionModel({
    this.id,
    required this.userId,
    this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.type,
    required this.amount,
    this.note,
    required this.transactionDate,
    required this.createdAt,
  });

  // Mengubah data SQLite menjadi objek TransactionModel.
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      userId: map['user_id'] as String,
      categoryId: map['category_id'] as int?,
      categoryName: map['category_name'] as String,
      categoryIcon: map['category_icon'] as String,
      type: map['type'] as String,
      amount: map['amount'] as int,
      note: map['note'] as String?,
      transactionDate: map['transaction_date'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  // Mengubah objek TransactionModel menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'category_name': categoryName,
      'category_icon': categoryIcon,
      'type': type,
      'amount': amount,
      'note': note,
      'transaction_date': transactionDate,
      'created_at': createdAt,
    };
  }

  // Membuat salinan transaksi dengan perubahan tertentu.
  TransactionModel copyWith({
    int? categoryId,
    String? categoryName,
    String? categoryIcon,
    String? type,
    int? amount,
    String? note,
    String? transactionDate,
  }) {
    return TransactionModel(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt,
    );
  }
}
