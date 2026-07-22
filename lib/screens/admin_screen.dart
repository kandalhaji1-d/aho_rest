import 'package:flutter/material.dart';
//import '../models/menu_item.dart';
import '../dialogs/add_item_dialog.dart';
import 'manage_tables_screen.dart';
import '../dialogs/add_menu_category_dialog.dart';
import '../services/supabase_service.dart';
import '../dialogs/edit_item_dialog.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> menuItems = [];
  Future<void> loadCategories() async {
    final data = await SupabaseService.client
        .from('menu_categories')
        .select()
        .order('sort_order');

    setState(() {
      categories = List<Map<String, dynamic>>.from(data);
    });
  }

  Future<void> loadMenuItems() async {
    final data = await SupabaseService.client
    .from('menu_items')
    .select('*, menu_categories(name)')
    .eq('is_available', true)
    .order('name');
    setState(() {
      menuItems = List<Map<String, dynamic>>.from(data);
    });
  }

  @override
  void initState() {
    super.initState();
    loadCategories();
    loadMenuItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("إدارة المطعم"),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: 55,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.category),
              label: const Text("إضافة فئة", style: TextStyle(fontSize: 18)),
              onPressed: () async {
                await showDialog(
                  context: context,
                  builder: (_) => const AddMenuCategoryDialog(),
                );

                await loadCategories();
              },
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            height: 55,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text("إضافة عنصر جديد", style: TextStyle(fontSize: 18)),
              onPressed: () async {
                await showDialog(
                  context: context,
                  builder: (_) => const AddItemDialog(),
                );

                await loadMenuItems();
              },
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            height: 55,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.table_restaurant),
              label: const Text(
                "إدارة الطوله",
                style: TextStyle(fontSize: 18),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageTablesScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 30),

          const Row(
            children: [
              Icon(Icons.restaurant_menu),
              SizedBox(width: 10),
              Text(
                "القائمة الحالية",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),

          ...menuItems.asMap().entries.map((entry) {
            //int index = entry.key;
            var food = entry.value;

            return Card(
              child: ListTile(
                title: Text(food['name']),
                subtitle: Text(
                  "N: ${food['price_normal']} | "
                  "S: ${food['price_special']} | "
                  "VIP: ${food['price_vip']}",
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) => EditItemDialog(item: food),
                        );

                        await loadMenuItems();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text("حذف الطعام"),
                              content: Text(
                                "هل أنت متأكد من رغبتك في الحذف؟ ${food["name"]}?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  child: const Text("الغاء"),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    await SupabaseService.client
                                        .from('menu_items')
                                        .update({'is_available': false})
                                        .eq('id', food['id']);

                                    await loadMenuItems();

                                    if (mounted) {
                                      Navigator.pop(context);
                                    }
                                  },
                                  child: const Text("حذف"),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
