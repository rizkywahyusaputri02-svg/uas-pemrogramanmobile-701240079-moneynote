class UserProfile {
  final String userId;
  final String? displayName;
  final String avatarKey;
  final String createdAt;

  const UserProfile({
    required this.userId,
    this.displayName,
    this.avatarKey = 'cat',
    required this.createdAt,
  });

  // Mengubah data SQLite menjadi objek UserProfile.
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      userId: map['user_id'] as String,
      displayName: map['display_name'] as String?,
      avatarKey: map['avatar_key'] as String? ?? 'cat',
      createdAt: map['created_at'] as String,
    );
  }

  // Mengubah objek UserProfile menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'display_name': displayName,
      'avatar_key': avatarKey,
      'created_at': createdAt,
    };
  }

  // Membuat salinan profil dengan perubahan tertentu.
  UserProfile copyWith({
    String? displayName,
    String? avatarKey,
  }) {
    return UserProfile(
      userId: userId,
      displayName: displayName ?? this.displayName,
      avatarKey: avatarKey ?? this.avatarKey,
      createdAt: createdAt,
    );
  }
}
