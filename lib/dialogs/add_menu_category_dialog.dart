import 'package:flutter/material.dart';

import '../services/supabase_service.dart';

class AddMenuCategoryDialog extends StatefulWidget {
  const AddMenuCategoryDialog({super.key});

  @override
  State<AddMenuCategoryDialog> createState() =>
      _AddMenuCategoryDialogState();
}

class _AddMenuCategoryDialogState
    extends State<AddMenuCategoryDialog> {

  final TextEditingController controller =
      TextEditingController();

  bool loading = false;

  Future<void> saveCategory() async {

    if (controller.text.trim().isEmpty) return;

    setState(() {
      loading = true;
    });

    await SupabaseService.client
        .from('menu_categories')
        .insert({

      'restaurant_id':
          'e0a047ae-d547-43e4-a93a-b0274b96916e',

      'name': controller.text.trim(),

      'sort_order': 0,

    });

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {

    return AlertDialog(

      title: const Text("Add Category"),

      content: TextField(
        controller: controller,
        decoration: const InputDecoration(
          labelText: "Category Name",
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

          onPressed: loading ? null : saveCategory,

          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Text("Save"),
        ),

      ],
    );
  }
}