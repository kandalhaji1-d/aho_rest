import 'package:flutter/material.dart';

import '../services/supabase_service.dart';

class AddCategoryDialog extends StatefulWidget {
  const AddCategoryDialog({super.key});

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  final TextEditingController controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Add Expense Category"),

      content: TextField(
        controller: controller,
        decoration: const InputDecoration(
          labelText: "Category Name",
          border: OutlineInputBorder(),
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
            if (controller.text.trim().isEmpty) return;

            await SupabaseService.client.from('expense_categories').insert({
              'restaurant_id': 'e0a047ae-d547-43e4-a93a-b0274b96916e',
              'name': controller.text.trim(),
            });

            if (mounted) {
              Navigator.pop(context, true);
            }
          },
          child: const Text("Save"),
        ),
      ],
    );
  }
}
