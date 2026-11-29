enum UserRole { student, admin }

class AppUser {
  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.mobile,
    required this.role,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String mobile;
  final UserRole role;

  String get fullName => '$firstName $lastName';
  bool get isAdmin => role == UserRole.admin;
}
