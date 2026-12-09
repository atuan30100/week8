enum UserRole { student, instructor, admin }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.role = UserRole.student,
    this.avatarUrl,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String? avatarUrl;

  AppUser copyWith({
    String? name,
    String? email,
    UserRole? role,
    String? avatarUrl,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
