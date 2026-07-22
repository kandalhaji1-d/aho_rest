import 'package:flutter/material.dart';

import '../services/supabase_service.dart';

class ManageTablesScreen extends StatefulWidget {
  const ManageTablesScreen({super.key});

  @override
  State<ManageTablesScreen> createState() => _ManageTablesScreenState();
}

class _ManageTablesScreenState extends State<ManageTablesScreen> {
  List<Map<String, dynamic>> tables = [];

  @override
  void initState() {
    super.initState();
    loadTables();
  }

  Future<void> loadTables() async {
    final data = await SupabaseService.client
        .from('restaurant_tables')
        .select()
        .eq('is_active', true)
        .order('table_number');

    setState(() {
      tables = List<Map<String, dynamic>>.from(data);
    });
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'occupied':
        return Colors.red;

      case 'reserved':
        return Colors.orange;

      default:
        return Colors.green;
    }
  }

  Future<void> addTable() async {
    final data = await SupabaseService.client
        .from('restaurant_tables')
        .select('table_number')
        .order('table_number', ascending: false)
        .limit(1);

    int newNumber = 1;

    final list = List<Map<String, dynamic>>.from(data);

    if (list.isNotEmpty) {
      newNumber = (list.first['table_number'] as int) + 1;
    }

    await SupabaseService.client.from('restaurant_tables').insert({
      'restaurant_id': 'e0a047ae-d547-43e4-a93a-b0274b96916e',

      'table_number': newNumber,

      'table_name': 'Table $newNumber',

      'seats': 4,

      'status': 'empty',

      'is_active': true,
    });

    await loadTables();
  }

  Future<void> deleteTable(Map<String, dynamic> table) async {
    if (table['status'] != 'empty') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Cannot delete Reserved or Occupied table."),
        ),
      );

      return;
    }

    await SupabaseService.client
        .from('restaurant_tables')
        .update({'is_active': false})
        .eq('id', table['id']);

    await loadTables();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ادارة طولة")),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            color: Colors.grey.shade200,

            child: Text(
              "مجموع الطولات : ${tables.length}",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),

          Expanded(
            child: ListView.builder(
              itemCount: tables.length,

              itemBuilder: (context, index) {
                final table = tables[index];

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: getStatusColor(table['status']),
                    ),

                    title: Text("الطوله ${table['table_number']}"),

                    subtitle: Text(table['status']),

                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),

                      onPressed: () {
                        showDialog(
                          context: context,

                          builder: (_) {
                            return AlertDialog(
                              title: const Text("حذف طولة"),

                              content: Text(
                                "حذف طولة ${table['table_number']} ?",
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
                                    Navigator.pop(context);

                                    await deleteTable(table);
                                  },

                                  child: const Text("حذف"),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),

        label: const Text("إضافة طوله"),

        onPressed: addTable,
      ),
    );
  }
}
