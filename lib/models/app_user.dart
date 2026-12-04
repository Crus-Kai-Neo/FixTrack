import 'json_helpers.dart';

enum UserRole { customer, business }

/// The logged-in user (from POST /auth/login and GET /auth/me).
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) {
    final roleText = str(j, ['role']).toLowerCase();
    return AppUser(
      id: str(j, ['user_id', 'id']),
      fullName: str(j, ['full_name', 'name']),
      email: str(j, ['email']),
      phone: str(j, ['phone']),
      role: roleText == 'business' ? UserRole.business : UserRole.customer,
    );
  }
}
