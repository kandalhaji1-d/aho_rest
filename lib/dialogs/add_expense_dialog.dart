import 'package:flutter/material.dart';

import '../models/expense_category.dart';
import '../services/supabase_service.dart';

class AddExpenseDialog extends StatefulWidget {
  const AddExpenseDialog({super.key});

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final TextEditingController descriptionController =
      TextEditingController();

  final TextEditingController amountController =
      TextEditingController();

  List<ExpenseCategory> categories = [];

  ExpenseCategory? selectedCategory;

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final data = await SupabaseService.client
          .from('expense_categories')
          .select('name')
          .order('name');

      categories = List<Map<String, dynamic>>.from(data)
          .map(
            (e) => ExpenseCategory(
              name: e['name'],
            ),
          )
          .toList();

      if (categories.isNotEmpty) {
        selectedCategory = categories.first;
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const AlertDialog(
        content: SizedBox(
          height: 80,
          child: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return AlertDialog(
      title: const Text("Add Expense"),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            DropdownButtonFormField<ExpenseCategory>(
              initialValue: selectedCategory,

              decoration: const InputDecoration(
                labelText: "Category",
              ),

              items: categories.map((category) {
                return DropdownMenuItem<ExpenseCategory>(
                  value: category,
                  child: Text(category.name),
                );
              }).toList(),

              onChanged: (value) {
                setState(() {
                  selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 15),

            TextField(
              controller: descriptionController,

              decoration: const InputDecoration(
                labelText: "Description",
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: amountController,

              keyboardType: TextInputType.number,

              decoration: const InputDecoration(
                labelText: "Amount",
              ),
            ),
                      ],
        ),
      ),

      actions: [

        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text("Cancel"),
        ),

        ElevatedButton(
          onPressed: () async {

            if (selectedCategory == null) return;

            final categoryData = await SupabaseService.client
                .from('expense_categories')
                .select('id')
                .eq('name', selectedCategory!.name)
                .limit(1);

            final categoryList =
                List<Map<String, dynamic>>.from(categoryData);

            if (categoryList.isEmpty) return;

            await SupabaseService.client
                .from('expenses')
                .insert({
              'restaurant_id':
                  'e0a047ae-d547-43e4-a93a-b0274b96916e',
              'category_id': categoryList.first['id'],
              'description': descriptionController.text.trim(),
              'amount':
                  double.tryParse(amountController.text.trim()) ?? 0,
              'expense_date':
                  DateTime.now().toIso8601String(),
            });

            if (!mounted) return;

            Navigator.pop(context, true);
          },
          child: const Text("Save"),
        ),
      ],
    );
  }

  @override
  void dispose() {
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }
}