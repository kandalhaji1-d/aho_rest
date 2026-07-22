import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_service.dart';

class EditItemDialog extends StatefulWidget {
  final Map<String, dynamic> item;

  const EditItemDialog({
    super.key,
    required this.item,
  });

  

  @override
  State<EditItemDialog> createState() => _EditItemDialogState();
}

class _EditItemDialogState extends State<EditItemDialog> {
  final _formKey = GlobalKey<FormState>();

  final ImagePicker picker = ImagePicker();

  late TextEditingController nameController;
  late TextEditingController normalPriceController;
  late TextEditingController specialPriceController;
  late TextEditingController vipPriceController;

  String imagePath = "";
  String? imageUrl;
  String? categoryId;

  List<Map<String, dynamic>> categories = [];

  Future<void> loadCategories() async {
  final data = await SupabaseService.client
      .from('menu_categories')
      .select()
      .order('sort_order');

  setState(() {
    categories = List<Map<String, dynamic>>.from(data);
  });
}


@override
void initState() {
  super.initState();

  nameController =
      TextEditingController(text: widget.item['name']);

  normalPriceController =
      TextEditingController(
    text: widget.item['price_normal'].toString(),
  );

  specialPriceController =
      TextEditingController(
    text: widget.item['price_special'].toString(),
  );

  vipPriceController =
      TextEditingController(
    text: widget.item['price_vip'].toString(),
  );

  imageUrl = widget.item['image_url'];

  categoryId = widget.item['category_id'];

  loadCategories();
}

Future<void> pickImage() async {
  final XFile? image =
      await picker.pickImage(source: ImageSource.gallery);

  if (image != null) {
    setState(() {
      imagePath = image.path;
    });
  }
}
@override
Widget build(BuildContext context) {
  return Dialog(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            const Text(
              "Edit Item",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            GestureDetector(
              onTap: pickImage,
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.grey.shade300,

                backgroundImage: imagePath.isNotEmpty
                    ? FileImage(File(imagePath))
                    : (imageUrl != null && imageUrl!.isNotEmpty)
                        ? NetworkImage(imageUrl!)
                        : null,

                child: imagePath.isEmpty &&
                        (imageUrl == null || imageUrl!.isEmpty)
                    ? const Icon(
                        Icons.camera_alt,
                        size: 40,
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 10),

            TextButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.photo),
              label: const Text("Change Image"),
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
              value: categoryId,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat['id'],
                  child: Text(cat['name']),
                );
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
                child: const Text("Save Changes"),
                 onPressed: () async {

      if (nameController.text.isEmpty ||
          normalPriceController.text.isEmpty ||
          specialPriceController.text.isEmpty ||
          vipPriceController.text.isEmpty) {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please fill all fields"),
          ),
        );

        return;
      }

      String? newImageUrl = imageUrl;

      if (imagePath.isNotEmpty) {

        final bytes = await File(imagePath).readAsBytes();

        final fileName =
            "item_${DateTime.now().millisecondsSinceEpoch}.png";

        await SupabaseService.client.storage
            .from('restaurant-assets')
            .uploadBinary(
              'menu/$fileName',
              bytes,
            );

        newImageUrl = SupabaseService.client.storage
            .from('restaurant-assets')
            .getPublicUrl(
              'menu/$fileName',
            );
      }

      await SupabaseService.client
          .from('menu_items')
          .update({

        'category_id': categoryId,

        'name': nameController.text.trim(),

        'price': double.parse(
          normalPriceController.text,
        ),

        'price_normal': double.parse(
          normalPriceController.text,
        ),

        'price_special': double.parse(
          specialPriceController.text,
        ),

        'price_vip': double.parse(
          vipPriceController.text,
        ),

        'image_url': newImageUrl,

      }).eq(
        'id',
        widget.item['id'],
      );

      if (mounted) {
        Navigator.pop(
          context,
          true,
        );
      }

    },
  ),
),
        ]
          ),
        ),
      ),
    );
  }
}