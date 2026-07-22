import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_service.dart';
import 'tables_screen.dart';
import 'accounts_screen.dart';
import 'admin_screen.dart';
import 'settings_screen.dart';
import '../widgets/app_drawer.dart';
import '../models/current_user.dart';
import '../models/user_role.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;
  String? logoUrl;

  final ImagePicker picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadLogo();
  }

  Future<void> loadLogo() async {
    final data = await SupabaseService.client
        .from('restaurant_settings')
        .select('logo_url')
        .limit(1)
        .single();

    setState(() {
      logoUrl = data['logo_url'];
    });
  }

  List<Widget> get pages {
    switch (CurrentUser.role) {
      case UserRole.manager:
        return [
          TablesScreen(),
          const AccountsScreen(),
          const AdminScreen(),
          const SettingsScreen(),
        ];

      case UserRole.cashier:
        return [TablesScreen(), const AccountsScreen()];

      case UserRole.waiter:
        return [TablesScreen(), const SizedBox()];
    }
  }

  Future<void> pickLogo() async {
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image == null) return;

    final bytes = await image.readAsBytes();

    final fileName = 'logo_${DateTime.now().millisecondsSinceEpoch}.png';

    await SupabaseService.client.storage
        .from('restaurant-assets')
        .uploadBinary('logo/$fileName', bytes);

    final url = SupabaseService.client.storage
        .from('restaurant-assets')
        .getPublicUrl('logo/$fileName');

    await SupabaseService.client
        .from('restaurant_settings')
        .update({'logo_url': url})
        .eq('restaurant_id', 'e0a047ae-d547-43e4-a93a-b0274b96916e');

    setState(() {
      logoUrl = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text("المطعم برج عنكاوه"), centerTitle: true),
      body: Column(
        children: [
          const SizedBox(height: 15),

          GestureDetector(
            onTap: pickLogo,
            child: CircleAvatar(
              radius: 50,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: logoUrl != null ? NetworkImage(logoUrl!) : null,

              child: logoUrl == null
                  ? const Icon(Icons.restaurant, size: 50)
                  : null,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            "تغيير الشعار",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),

          const SizedBox(height: 10),

          const Text(
            "المطعم برج عنكاوه",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const Text("info@ahorest.com"),
          const Text("+964 750 000 0000"),

          const SizedBox(height: 15),

          Expanded(child: pages[selectedIndex]),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: selectedIndex,
        onTap: (index) {
          if (index < pages.length) {
            setState(() {
              selectedIndex = index;
            });
          }
        },
        items: CurrentUser.role == UserRole.manager
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.table_bar),
                  label: "طاوله",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long),
                  label: "الحسابات",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.admin_panel_settings),
                  label: "مسؤل",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.settings),
                  label: "إعدادات",
                ),
              ]
            : CurrentUser.role == UserRole.cashier
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.table_bar),
                  label: "الطاولات",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long),
                  label: "الحسابات",
                ),
              ]
            : const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.table_bar),
                  label: "الطاولات",
                ),
                BottomNavigationBarItem(icon: Icon(Icons.lock), label: ""),
              ],
      ),
    );
  }
}
