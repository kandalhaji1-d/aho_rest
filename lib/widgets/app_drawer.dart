import 'package:flutter/material.dart';
import '../screens/user_accounts_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/admin_screen.dart';
import '../screens/login_screen.dart';
import '../models/current_user.dart';
import '../models/user_role.dart';
import '../screens/expenses_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const DrawerHeader(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    child: Icon(Icons.restaurant, size: 40),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Aho Restaurant",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.people),
                title: const Text("User Accounts"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const UserAccountsScreen(),
                    ),
                  );
                },
              ),
            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.store),
                title: const Text("Restaurant Information"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),

            ListTile(
              leading: const Icon(Icons.table_restaurant),
              title: const Text("Manage Tables"),
              onTap: () {},
            ),

            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text("Menu Management"),
                subtitle: const Text("Food, Drinks and Shisha"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                  );
                },
              ),
            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.bar_chart),
                title: const Text("Sales Reports"),
                onTap: () {},
              ),
            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.attach_money),
                title: const Text("Expenses"),
                subtitle: const Text("Restaurant expenses"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                  );
                },
              ),
            if (CurrentUser.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.print),
                title: const Text("Printer Settings"),
                onTap: () {},
              ),

            const Spacer(),

            const Divider(),

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Logout"),
              onTap: () async {
                bool? logout = await showDialog<bool>(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text("Logout"),
                      content: const Text("Are you sure you want to logout?"),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context, false);
                          },
                          child: const Text("Cancel"),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context, true);
                          },
                          child: const Text("Logout"),
                        ),
                      ],
                    );
                  },
                );

                if (logout == true) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
