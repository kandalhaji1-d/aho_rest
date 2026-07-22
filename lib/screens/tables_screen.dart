import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../models/table_model.dart';
import '../services/supabase_service.dart';

import 'order_details_screen.dart';
import 'reservation_details_screen.dart';
import 'reserve_table_dialog.dart';
import 'table_order_screen.dart';
import 'package:intl/intl.dart';

class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {

String formatIQD(dynamic amount) {
  return NumberFormat('#,###', 'en_US')
      .format((amount as num).toDouble());
}

  List<TableModel> tables = [];
  Map<int, OrderModel> orders = {};

  @override
  void initState() {
    super.initState();
    loadTables();
  }

  TableStatus tableStatusFromText(String? status) {
    switch (status) {
      case 'occupied':
        return TableStatus.occupied;
      case 'reserved':
        return TableStatus.reserved;
      default:
        return TableStatus.empty;
    }
  }

  Future<void> loadTables() async {
    try {
      final tableData = await SupabaseService.client
    .from('restaurant_tables')
    .select('id, table_number, status')
    .eq('is_active', true)
    .order('table_number');

      final tableRows = List<Map<String, dynamic>>.from(tableData);

      final loadedTables = tableRows.map((row) {
        return TableModel(
          tableNumber: row['table_number'] as int,
          status: tableStatusFromText(row['status']?.toString()),
        );
      }).toList();

      final tableIdsByNumber = <int, dynamic>{};

      for (final row in tableRows) {
        tableIdsByNumber[row['table_number'] as int] = row['id'];
      }

      final orderData = await SupabaseService.client
          .from('orders')
          .select('id, table_id, total, created_at')
          .eq('status', 'Open')
          .order('created_at', ascending: false);

      final openOrders = List<Map<String, dynamic>>.from(orderData);
      final latestOpenOrdersByTableId = <dynamic, Map<String, dynamic>>{};

      for (final order in openOrders) {
        final tableId = order['table_id'];

        if (!latestOpenOrdersByTableId.containsKey(tableId)) {
          latestOpenOrdersByTableId[tableId] = order;
        }
      }

      final orderIds = latestOpenOrdersByTableId.values
          .map((order) => order['id'])
          .toList();

      List<Map<String, dynamic>> orderItems = [];
      Map<dynamic, String> menuItemNames = {};

      if (orderIds.isNotEmpty) {
        final itemData = await SupabaseService.client
            .from('order_items')
            .select('order_id, menu_item_id, quantity, unit_price')
            .inFilter('order_id', orderIds);

        orderItems = List<Map<String, dynamic>>.from(itemData);

        final menuItemIds = orderItems
            .map((item) => item['menu_item_id'])
            .where((id) => id != null)
            .toSet()
            .toList();

        if (menuItemIds.isNotEmpty) {
          final menuItemData = await SupabaseService.client
              .from('menu_items')
              .select('id, name')
              .inFilter('id', menuItemIds);

          for (final item in List<Map<String, dynamic>>.from(menuItemData)) {
            menuItemNames[item['id']] = item['name']?.toString() ?? "";
          }
        }
      }

      final loadedOrders = <int, OrderModel>{};

      for (final table in loadedTables) {
        if (table.status != TableStatus.occupied) continue;

        final tableId = tableIdsByNumber[table.tableNumber];

        final order = latestOpenOrdersByTableId[tableId];

        if (order == null) {
          loadedOrders[table.tableNumber] = OrderModel(
            tableNumber: table.tableNumber,
            items: [],
            total: 0,
          );
          continue;
        }

        final items = orderItems
            .where((item) => item['order_id'] == order['id'])
            .map((item) {
              final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
              final price = (item['unit_price'] as num?)?.toDouble() ?? 0;

              return {
                "name": menuItemNames[item['menu_item_id']] ?? "",
                "price": price,
                "count": quantity,
              };
            })
            .toList();

        loadedOrders[table.tableNumber] = OrderModel(
          tableNumber: table.tableNumber,
          items: items,
          total: (order['total'] as num?)?.toDouble() ?? 0,
        );
      }

      if (!mounted) return;

      setState(() {
        tables = loadedTables;
        orders = loadedOrders;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to load tables: $error")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(10),

      itemCount: tables.length,

      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),

      itemBuilder: (context, index) {
        final table = tables[index];

        final order = orders[table.tableNumber];

        int totalItems = 0;

        if (order != null) {
          for (var item in order.items) {
            totalItems += item["count"] as int;
          }
        }

        Color tableColor;

        switch (table.status) {
          case TableStatus.empty:
            tableColor = Colors.green;
            break;

          case TableStatus.reserved:
            tableColor = Colors.orange;
            break;

          case TableStatus.occupied:
            tableColor = Colors.red;
            break;
        }

        return InkWell(
          onTap: () async {
            if (table.status == TableStatus.empty) {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TableOrderScreen(tableNumber: table.tableNumber),
                ),
              );

              if (result == true && mounted) {
                await loadTables();
              }
            } else if (table.status == TableStatus.reserved) {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReservationDetailsScreen(table: table),
                ),
              );

              if (mounted) {
                await loadTables();
              }
            } else {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderDetailsScreen(order: order!),
                ),
              );

              if (mounted) {
                await loadTables();
              }
            }
          },

          onLongPress: () async {
            if (table.status != TableStatus.empty) return;

            final result = await showDialog(
              context: context,
              builder: (_) => ReserveTableDialog(table: table),
            );

            if (result == true && mounted) {
              await loadTables();
            }
          },

          child: Card(
            color: tableColor,
            elevation: 5,

            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Table ${table.tableNumber}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (table.status == TableStatus.empty)
                    const Text("Empty", style: TextStyle(color: Colors.white)),

                  if (table.status == TableStatus.reserved)
                    Column(
                      children: [
                        const Text(
                          "Reserved",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          table.reservedName,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),

                  if (table.status == TableStatus.occupied)
                    Column(
                      children: [
                        Text(
                          "$totalItems Items",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          "${formatIQD(order?.total ?? 0)} IQD",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
