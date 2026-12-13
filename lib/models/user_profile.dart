class UserProfile {
  final String userId;
  final String? displayName;
  final String avatarKey;
  final int openingBalance;
  final String createdAt;

  const UserProfile({
    required this.userId,
    this.displayName,
    this.avatarKey = 'cat',
    this.openingBalance = 0,
    required this.createdAt,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      userId: map['user_id'] as String,
      displayName: map['display_name'] as String?,
      avatarKey: map['avatar_key'] as String? ?? 'cat',
      openingBalance: (map['opening_balance'] as num?)?.toInt() ?? 0,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'display_name': displayName,
      'avatar_key': avatarKey,
      'opening_balance': openingBalance,
      'created_at': createdAt,
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? avatarKey,
    int? openingBalance,
  }) {
    return UserProfile(
      userId: userId,
      displayName: displayName ?? this.displayName,
      avatarKey: avatarKey ?? this.avatarKey,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt,
    );
  }
}