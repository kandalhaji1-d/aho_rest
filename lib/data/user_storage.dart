import '../models/user_account.dart';
import '../models/user_role.dart';

class UserStorage {
  static List<UserAccount> users = [
    UserAccount(
      fullName: "Restaurant Manager",
      username: "manager",
      password: "1234",
      phone: "07500000000",
      role: UserRole.manager,
    ),
  ];
}