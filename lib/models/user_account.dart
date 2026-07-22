import 'user_role.dart';

class UserAccount {
  String fullName;
  String username;
  String password;
  String phone;
  UserRole role;

  UserAccount({
    required this.fullName,
    required this.username,
    required this.password,
    required this.phone,
    required this.role,
  });
}