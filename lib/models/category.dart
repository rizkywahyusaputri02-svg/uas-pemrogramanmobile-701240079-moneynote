class Category {
  final int? id;
  final String userId;
  final String name;
  final String icon;
  final String type;
  final bool isDefault;
  final bool isDeleted;
  final String createdAt;

  const Category({
    this.id,
    required this.userId,
    required this.name,
    required this.icon,
    required this.type,
    this.isDefault = false,
    this.isDeleted = false,
    required this.createdAt,
  });

  // Mengubah data SQLite menjadi objek Category.
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as int?,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      icon: map['icon'] as String,
      type: map['type'] as String,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  // Mengubah objek Category menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'icon': icon,
      'type': type,
      'is_default': isDefault ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt,
    };
  }

  // Membuat salinan kategori dengan perubahan tertentu.
  Category copyWith({
    String? name,
    String? icon,
    String? type,
    bool? isDefault,
    bool? isDeleted,
  }) {
    return Category(
      id: id,
      userId: userId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
    );
  }
}
