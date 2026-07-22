import 'package:flutter/material.dart';
import '../models/current_user.dart';
//import '../models/user_account.dart';
import 'dashboard_screen.dart';
import '../services/supabase_service.dart';
import '../models/user_role.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  Future<void> login() async {
    print("Username: ${usernameController.text}");
    print("Password: ${passwordController.text}");
    final result = await SupabaseService.client
        .from('users')
        .select()
        .eq('username', usernameController.text.trim())
        .eq('password', passwordController.text.trim())
        .maybeSingle();

    print(result);

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Wrong username or password")),
      );
      return;
    }

    CurrentUser.username = result['username'];
    CurrentUser.role = UserRole.values.firstWhere(
  (e) => e.name.toLowerCase() == result['role'].toString().toLowerCase(),
);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.orange.shade50,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              const Icon(Icons.restaurant, size: 100, color: Colors.orange),

              const SizedBox(height: 15),

              const Text(
                "مدير مطعم",
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 40),

              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: "اسم المستخدم",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "رقم سري",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    await login();
                  },
                  child: const Text("تسجيل دخول"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
