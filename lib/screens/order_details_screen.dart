import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../services/supabase_service.dart';
import 'menu_screen.dart';
import '../services/printer_service.dart';
import 'package:intl/intl.dart';

class OrderDetailsScreen extends StatefulWidget {
  final OrderModel order;

  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {

  String formatIQD(dynamic amount) {
  final value = (amount as num).toDouble();
  return NumberFormat('#,###', 'en_US').format(value);
}

  double get total {
    double t = 0;

    for (var item in widget.order.items) {
      t += (item["price"] as num) * (item["count"] as int);
    }

    return t;
  }

  Future<Map<String, dynamic>?> loadCurrentOrder() async {
    final tableData = await SupabaseService.client
        .from('restaurant_tables')
        .select('id')
        .eq('table_number', widget.order.tableNumber)
        .limit(1);

    final tables = List<Map<String, dynamic>>.from(tableData);

    if (tables.isEmpty) return null;

    final orderData = await SupabaseService.client
        .from('orders')
        .select('id, table_id, subtotal, total, created_at')
        .eq('table_id', tables.first['id'])
        .eq('status', 'Open')
        .order('created_at', ascending: false)
        .limit(1);

    final orders = List<Map<String, dynamic>>.from(orderData);

    if (orders.isEmpty) return null;

    return orders.first;
  }

  Future<void> refreshOrderItemsFromSupabase() async {
    final order = await loadCurrentOrder();

    if (order == null) return;

    final itemData = await SupabaseService.client
        .from('order_items')
        .select('menu_item_id, quantity, unit_price')
        .eq('order_id', order['id']);

    final orderItems = List<Map<String, dynamic>>.from(itemData);
    final menuItemIds = orderItems
        .map((item) => item['menu_item_id'])
        .where((id) => id != null)
        .toSet()
        .toList();

    final menuItemNames = <dynamic, String>{};
    final menuItemCategories = <dynamic, String>{};

    if (menuItemIds.isNotEmpty) {
      final menuItemData = await SupabaseService.client
          .from('menu_items')
          .select('id, name, menu_categories(name)')
          .inFilter('id', menuItemIds);

      for (final item in List<Map<String, dynamic>>.from(menuItemData)) {
        menuItemNames[item['id']] = item['name']?.toString() ?? "";

        menuItemCategories[item['id']] =
            item['menu_categories']?['name']?.toString() ?? "";
      }
    }

    final items = orderItems.map((item) {
      return {
        "name": menuItemNames[item['menu_item_id']] ?? "",

        "price": (item['unit_price'] as num?)?.toDouble() ?? 0,

        "count": (item['quantity'] as num?)?.toInt() ?? 0,

        "category": menuItemCategories[item['menu_item_id']] ?? "",
      };
    }).toList();

    if (!mounted) return;

    setState(() {
      widget.order.items = items;
      widget.order.total = total;
    });
  }

  Future<Map<String, Map<String, dynamic>>> loadMenuItemsByName() async {
    final names = widget.order.items
        .map((item) => item["name"]?.toString() ?? "")
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();

    if (names.isEmpty) return {};

    final data = await SupabaseService.client
        .from('menu_items')
        .select('id, name, menu_categories(name)')
        .inFilter('name', names);

    final result = <String, Map<String, dynamic>>{};

    for (final item in List<Map<String, dynamic>>.from(data)) {
      result[item['name'].toString()] = item;
    }

    return result;
  }

  Future<void> saveChangesToSupabase() async {
    final order = await loadCurrentOrder();

    if (order == null) return;

    final orderId = order['id'];
    final menuItemsByName = await loadMenuItemsByName();

    final existingData = await SupabaseService.client
        .from('order_items')
        .select('id, menu_item_id')
        .eq('order_id', orderId);

    final existingItems = List<Map<String, dynamic>>.from(existingData);
    final currentMenuItemIds = <dynamic>{};

    for (final item in widget.order.items) {
      final name = item["name"]?.toString() ?? "";
      final menuItem = menuItemsByName[name];

      if (menuItem == null) continue;

      final menuItemId = menuItem['id'];
      final count = (item["count"] as num?)?.toInt() ?? 0;
      final price = (item["price"] as num?)?.toDouble() ?? 0;

      if (count <= 0) continue;

      currentMenuItemIds.add(menuItemId);

      final existingItem = existingItems
          .cast<Map<String, dynamic>?>()
          .firstWhere(
            (row) => row?['menu_item_id'] == menuItemId,
            orElse: () => null,
          );

      if (existingItem == null) {
        await SupabaseService.client.from('order_items').insert({
          'order_id': orderId,
          'menu_item_id': menuItemId,
          'quantity': count,
          'unit_price': price,
          'total_price': price * count,
        });
      } else {
        await SupabaseService.client
            .from('order_items')
            .update({
              'quantity': count,
              'unit_price': price,
              'total_price': price * count,
            })
            .eq('id', existingItem['id']);
      }
    }

    for (final item in existingItems) {
      if (!currentMenuItemIds.contains(item['menu_item_id'])) {
        await SupabaseService.client
            .from('order_items')
            .delete()
            .eq('id', item['id']);
      }
    }

    await SupabaseService.client
        .from('orders')
        .update({'subtotal': total, 'total': total})
        .eq('id', orderId);

    widget.order.total = total;
  }

  Future<void> completeOrderInSupabase() async {
    final tableData = await SupabaseService.client
        .from('restaurant_tables')
        .select('id')
        .eq('table_number', widget.order.tableNumber)
        .limit(1);

    final tables = List<Map<String, dynamic>>.from(tableData);

    final order = await loadCurrentOrder();

    if (order != null) {
      await SupabaseService.client
          .from('orders')
          .update({'status': 'Completed', 'subtotal': total, 'total': total})
          .eq('id', order['id']);
    }

    if (tables.isNotEmpty) {
      await SupabaseService.client
          .from('restaurant_tables')
          .update({'status': 'empty'})
          .eq('id', tables.first['id']);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Table ${widget.order.tableNumber}")),

      body: Padding(
        padding: const EdgeInsets.all(15),

        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: widget.order.items.length,

                itemBuilder: (context, index) {
                  final item = widget.order.items[index];

                  return Card(
                    child: ListTile(
                      title: Text(item["name"]),

                      subtitle: Text(formatIQD(item["price"])),

                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (item["count"] > 1) {
                                  item["count"]--;
                                } else {
                                  if (widget.order.items.length == 1) {
                                    showDialog(
                                      context: context,
                                      builder: (context) {
                                        return AlertDialog(
                                          title: const Text("إغلاق الطاولة"),
                                          content: const Text(
                                            "لا توجد عناصر متبقية. هل تريد إغلاق هذه الطاولة؟",
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () {
                                                Navigator.pop(context);
                                              },
                                              child: const Text("إلغاء"),
                                            ),
                                            ElevatedButton(
                                              onPressed: () async {
                                                try {
                                                  await completeOrderInSupabase();

                                                  if (!context.mounted) return;

                                                  Navigator.pop(context);

                                                  Navigator.pop(context, true);
                                                } catch (error) {
                                                  if (!context.mounted) return;

                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        "Failed to complete order: $error",
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                              child: const Text("أغلق"),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  } else {
                                    widget.order.items.removeAt(index);
                                  }
                                }
                              });
                            },
                          ),

                          Text(item["count"].toString()),

                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                item["count"]++;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Text(
  "Total: IQD ${formatIQD(total)}",
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text("إضافة عناصر"),
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MenuScreen(
                        tableNumber: widget.order.tableNumber,
                        addToExistingOrder: true,
                      ),
                    ),
                  );

                  if (result == true) {
                    await refreshOrderItemsFromSupabase();
                  }

                  if (mounted) {
                    setState(() {
                      widget.order.total = total;
                    });
                  }
                },
              ),
            ),

            const SizedBox(height: 10),

            // SEND ORDER
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.restaurant),
                label: const Text("إرسال الطلب"),

                onPressed: () async {
                  try {
                    await saveChangesToSupabase();
                    await refreshOrderItemsFromSupabase();

                    await PrinterService.printKitchenOrder(
                      tableName: "Table ${widget.order.tableNumber}",
                      items: widget.order.items,
                    );

                    await PrinterService.printHookahOrder(
                      tableName: "Table ${widget.order.tableNumber}",
                      items: widget.order.items,
                    );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text("Order Sent")));
                  } catch (error) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Printer Error: $error")),
                    );
                  }
                },
              ),
            ),

            const SizedBox(height: 10),

            // CASHIER RECEIPT
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.print),
                label: const Text("طباعة الفاتورة"),

                onPressed: () async {
                  try {
                    await saveChangesToSupabase();

                    await refreshOrderItemsFromSupabase();

                    await PrinterService.printReceipt(
                      tableName: "Table ${widget.order.tableNumber}",
                      items: widget.order.items,
                      total: total,
                    );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Receipt Printed")),
                    );
                  } catch (error) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Printer Error: $error")),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () async {
                  try {
                    await saveChangesToSupabase();

                    if (!context.mounted) return;

                    Navigator.pop(context, true);
                  } catch (error) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed to save changes: $error")),
                    );
                  }
                },

                child: const Text("حفظ التغييرات"),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () async {
                  try {
                    await completeOrderInSupabase();

                    if (!context.mounted) return;

                    Navigator.pop(context, true);
                  } catch (error) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Failed to complete order: $error"),
                      ),
                    );
                  }
                },

                child: const Text("إغلاق الطاولة"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
