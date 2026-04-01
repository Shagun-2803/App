/// A single user profile stored locally
class UserProfile {
  final String id;
  final String name;
  final String role;
  final String emoji; // avatar emoji
  final bool   isActive; // currently selected profile

  const UserProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.emoji,
    this.isActive = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id:       json['id']       as String,
    name:     json['name']     as String,
    role:     json['role']     as String,
    emoji:    json['emoji']    as String,
    isActive: (json['isActive'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id':       id,
    'name':     name,
    'role':     role,
    'emoji':    emoji,
    'isActive': isActive,
  };

  UserProfile copyWith({
    String? name,
    String? role,
    String? emoji,
    bool?   isActive,
  }) => UserProfile(
    id:       id,
    name:     name     ?? this.name,
    role:     role     ?? this.role,
    emoji:    emoji    ?? this.emoji,
    isActive: isActive ?? this.isActive,
  );

  /// Default profiles for Team Valorian
  static List<UserProfile> get defaults => [
    const UserProfile(
      id: 'user_1', name: 'Shagun',
      role: 'App Developer · PCCOE',
      emoji: '👩‍💻', isActive: true,
    ),
  ];
}
