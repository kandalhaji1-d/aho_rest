import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/price_selector.dart';
import '../services/supabase_service.dart';

class MenuScreen extends StatefulWidget {
  final int tableNumber;
  final bool addToExistingOrder;

  const MenuScreen({super.key, required this.tableNumber, this.addToExistingOrder = false});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String selectedCategory = "طعام";
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> menuItems = [];

  String formatIQD(num amount) {
    return "${NumberFormat('#,###', 'en_US').format(amount)} IQD";
  }

  Future<void> loadMenuItems() async {
    final data = await SupabaseService.client
        .from('menu_items')
        .select()
        .eq('is_available', true)
        .order('name');

    if (!mounted) return;

    setState(() {
      menuItems = List<Map<String, dynamic>>.from(data).map((item) {
        return {...item, 'normal_count': 0, 'special_count': 0, 'vip_count': 0};
      }).toList();
    });
  }

  Future<void> loadCategories() async {
    final data = await SupabaseService.client
        .from('menu_categories')
        .select()
        .eq('is_active', true)
        .order('sort_order');

    if (!mounted) return;

    setState(() {
      categories = List<Map<String, dynamic>>.from(data);

      if (categories.isNotEmpty) {
        selectedCategory = categories.first['name'].toString();
      }
    });
  }

  Future<void> saveOrderToSupabase(List<Map<String, dynamic>> selectedItems, double total) async {
    final tableData = await SupabaseService.client
        .from('restaurant_tables')
        .select('id')
        .eq('table_number', widget.tableNumber)
        .limit(1);

    final tables = List<Map<String, dynamic>>.from(tableData);

    if (tables.isEmpty) return;

    final tableId = tables.first['id'];

    Map<String, dynamic>? order;

    if (widget.addToExistingOrder) {
      final orderData = await SupabaseService.client
          .from('orders')
          .select('id, total, subtotal, created_at')
          .eq('table_id', tableId)
          .eq('status', 'Open')
          .order('created_at', ascending: false)
          .limit(1);

      final openOrders = List<Map<String, dynamic>>.from(orderData);

      if (openOrders.isNotEmpty) {
        order = openOrders.first;
      }
    }

    order ??= await SupabaseService.client
        .from('orders')
        .insert({
          'restaurant_id': 'e0a047ae-d547-43e4-a93a-b0274b96916e',
          'table_id': tableId,
          'status': 'Open',
          'subtotal': total,
          'discount': 0,
          'tax': 0,
          'total': total,
          'payment_status': 'Unpaid',
        })
        .select()
        .single();

    final orderId = order['id'];

    final existingData = await SupabaseService.client
        .from('order_items')
        .select('id, menu_item_id, quantity, unit_price, total_price')
        .eq('order_id', orderId);

    final existingItems = List<Map<String, dynamic>>.from(existingData);

    for (final item in selectedItems) {
  final menuItemId = item['id'];

  final priceTypes = [
    {
      "type": "normal",
      "price": (item['price_normal'] as num).toDouble(),
      "count": item['normal_count'] as int,
    },
    {
      "type": "special",
      "price": (item['price_special'] as num).toDouble(),
      "count": item['special_count'] as int,
    },
    {
      "type": "vip",
      "price": (item['price_vip'] as num).toDouble(),
      "count": item['vip_count'] as int,
    },
  ];

  for (final row in priceTypes) {
    final priceType = row["type"] as String;
    final price = row["price"] as double;
    final addedCount = row["count"] as int;

    if (addedCount == 0) continue;

      final existingItem = existingItems.cast<Map<String, dynamic>?>().firstWhere(
  (row) =>
      row?['menu_item_id'] == menuItemId &&
      row?['price_type'] == priceType,
  orElse: () => null,
);

      if (existingItem == null) {
        final insertedItem = await SupabaseService.client
            .from('order_items')
            .insert({
              'order_id': orderId,
              'menu_item_id': menuItemId,
              'price_type': priceType,
              'quantity': addedCount,
              'unit_price': price,
              'total_price': price * addedCount,
              
            })
            .select('id, menu_item_id, price_type, quantity, unit_price, total_price')
            .single();

        existingItems.add(Map<String, dynamic>.from(insertedItem));
      } else {
        final oldCount = (existingItem['quantity'] as num?)?.toInt() ?? 0;
        final newCount = oldCount + addedCount;

        await SupabaseService.client
            .from('order_items')
            .update({'quantity': newCount, 'unit_price': price, 'total_price': price * newCount})
            .eq('id', existingItem['id']);

        existingItem['quantity'] = newCount;
        existingItem['unit_price'] = price;
        existingItem['total_price'] = price * newCount;
      }
     }
   }

    double newTotal = 0;

    for (final item in existingItems) {
      newTotal += (item['total_price'] as num?)?.toDouble() ?? 0;
    }

    await SupabaseService.client
        .from('orders')
        .update({'subtotal': newTotal, 'total': newTotal})
        .eq('id', orderId);

    await SupabaseService.client
        .from('restaurant_tables')
        .update({'status': 'occupied'})
        .eq('table_number', widget.tableNumber);
  }

  @override
  void initState() {
    super.initState();
    loadMenuItems();
    loadCategories();
  }

  ButtonStyle categoryStyle(bool selected) {
    return ElevatedButton.styleFrom(
      elevation: selected ? 4 : 0,
      backgroundColor: selected ? Colors.orange : Colors.grey.shade200,
      foregroundColor: selected ? Colors.white : Colors.black,
      minimumSize: const Size(100, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    );
  }

  @override
  Widget build(BuildContext context) {
    double total = 0;

    for (var item in menuItems) {
      total += ((item['price_normal'] ?? 0) as num) * ((item['normal_count'] ?? 0) as int);

      total += ((item['price_special'] ?? 0) as num) * ((item['special_count'] ?? 0) as int);

      total += ((item['price_vip'] ?? 0) as num) * ((item['vip_count'] ?? 0) as int);
    }

    final filteredItems = menuItems.where((food) {
      final category = categories.firstWhere(
        (c) => c['id'] == food['category_id'],
        orElse: () => {},
      );

      return category.isNotEmpty && category['name'] == selectedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Table ${widget.tableNumber}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = categories[index];

                  return ElevatedButton(
                    style: categoryStyle(selectedCategory == category['name']),
                    onPressed: () {
                      setState(() {
                        selectedCategory = category['name'].toString();
                      });
                    },
                    child: Text(category['name'].toString()),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 20),
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];

                return Card(
                  elevation: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 65,
                        height: 65,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: item['image_url'] != null
                            ? Image.network(
                                item['image_url'],
                                width: 65,
                                height: 65,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.fastfood, color: Colors.orange, size: 34);
                                },
                              )
                            : const Icon(Icons.fastfood, color: Colors.orange, size: 34),
                      ),
                    ),
                    title: Text(
                      item['name'].toString(),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),

                        PriceSelector(
                          title: "عادی",
                          price: (item['price_normal'] as num).toDouble(),
                          count: item['normal_count'],
                          onAdd: () {
                            setState(() {
                              item['normal_count']++;
                            });
                          },
                          onRemove: () {
                            setState(() {
                              if (item['normal_count'] > 0) {
                                item['normal_count']--;
                              }
                            });
                          },
                        ),

                        PriceSelector(
                          title: "مخصوص",
                          price: (item['price_special'] as num).toDouble(),
                          count: item['special_count'],
                          onAdd: () {
                            setState(() {
                              item['special_count']++;
                            });
                          },
                          onRemove: () {
                            setState(() {
                              if (item['special_count'] > 0) {
                                item['special_count']--;
                              }
                            });
                          },
                        ),

                        PriceSelector(
                          title: "VIP",
                          price: (item['price_vip'] as num).toDouble(),
                          count: item['vip_count'],
                          onAdd: () {
                            setState(() {
                              item['vip_count']++;
                            });
                          },
                          onRemove: () {
                            setState(() {
                              if (item['vip_count'] > 0) {
                                item['vip_count']--;
                              }
                            });
                          },
                        ),
                      ],
                    ), // Column
                  ), //
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "المجموع",
                        style: TextStyle(color: Colors.white70, letterSpacing: 2),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        formatIQD(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: Icon(widget.addToExistingOrder ? Icons.add_shopping_cart : Icons.save),
                    label: Text(widget.addToExistingOrder ? "إضافة عناصر" : "حفظ الطلب"),
                    onPressed: () async {
                      List<Map<String, dynamic>> selectedItems = [];

                      for (var food in menuItems) {
                        if ((food['normal_count'] ?? 0) > 0 ||
                            (food['special_count'] ?? 0) > 0 ||
                            (food['vip_count'] ?? 0) > 0) {
                          selectedItems.add({
                            "id": food['id'],
                            "name": food['name'],

                            "price_normal": food['price_normal'],
                            "price_special": food['price_special'],
                            "price_vip": food['price_vip'],

                            "normal_count": food['normal_count'],
                            "special_count": food['special_count'],
                            "vip_count": food['vip_count'],
                          });
                        }
                      }

                      await saveOrderToSupabase(selectedItems, total);

                      for (var food in menuItems) {
                        food['normal_count'] = 0;
                        food['special_count'] = 0;
                        food['vip_count'] = 0;
                      }

                      if (!context.mounted) return;

                      Navigator.pop(context, true);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
