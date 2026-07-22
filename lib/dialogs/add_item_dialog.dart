import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_service.dart';

class AddItemDialog extends StatefulWidget {
  const AddItemDialog({super.key});
  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController normalPriceController = TextEditingController();
  final TextEditingController specialPriceController = TextEditingController();
  final TextEditingController vipPriceController = TextEditingController();
  final ImagePicker picker = ImagePicker();
  String imagePath = "";
  String? categoryId;

  List<Map<String, dynamic>> categories = [];
  Future<void> pickImage() async {
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        imagePath = image.path;
      });
    }
  }

  Future<void> loadCategories() async {
    final data = await SupabaseService.client.from('menu_categories').select().order('sort_order');

    setState(() {
      categories = List<Map<String, dynamic>>.from(data);

      if (categories.isNotEmpty) {
        categoryId = categories.first['id'];
      }
    });
  }

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Add New Item",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: pickImage,
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey.shade300,
                  backgroundImage: imagePath.isNotEmpty ? FileImage(File(imagePath)) : null,
                  child: imagePath.isEmpty ? const Icon(Icons.camera_alt, size: 40) : null,
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: pickImage,
                icon: const Icon(Icons.photo),
                label: const Text("Select Image"),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Item Name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: normalPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Normal Price",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 15),

              TextFormField(
                controller: specialPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Special Price",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 15),

              TextFormField(
                controller: vipPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "VIP Price",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: categories.map((cat) {
                  return DropdownMenuItem<String>(value: cat['id'], child: Text(cat['name']));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    categoryId = value;
                  });
                },
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Please enter item name")));
                      return;
                    }
                    if (normalPriceController.text.isEmpty ||
                        specialPriceController.text.isEmpty ||
                        vipPriceController.text.isEmpty) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text("Please enter all prices")));
                      return;
                    }

                    String? imageUrl;

                    if (imagePath.isNotEmpty) {
                      final bytes = await File(imagePath).readAsBytes();

                      final fileName = 'item_${DateTime.now().millisecondsSinceEpoch}.png';

                      await SupabaseService.client.storage
                          .from('restaurant-assets')
                          .uploadBinary('menu/$fileName', bytes);

                      imageUrl = SupabaseService.client.storage
                          .from('restaurant-assets')
                          .getPublicUrl('menu/$fileName');
                    }

                    await SupabaseService.client.from('menu_items').insert({
                      'restaurant_id': 'e0a047ae-d547-43e4-a93a-b0274b96916e',

                      'category_id': categoryId,

                      'name': nameController.text.trim(),

                      'price': double.parse(normalPriceController.text),
                      'price_normal': double.parse(normalPriceController.text),
                      'price_special': double.parse(specialPriceController.text),
                      'price_vip': double.parse(vipPriceController.text),

                      'image_url': imageUrl,

                      'is_available': true,
                    });
                    print("Item Saved");

                    if (mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: const Text("Save"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
