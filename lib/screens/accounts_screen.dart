import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/supabase_service.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String formatIQD(dynamic amount) {
    return NumberFormat('#,###', 'en_US').format((amount as num).toDouble());
  }

  Timer? _timer;
  DateTime? _lastBusinessDate;

  DateTime getBusinessDate() {
    final now = DateTime.now();

    if (now.hour < 4) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    }

    return DateTime(now.year, now.month, now.day);
  }

  List<Map<String, dynamic>> activeOrders = [];
  List<Map<String, dynamic>> completedOrders = [];

  double currentRevenue = 0;
  double dailyRevenue = 0;
  double averageOrder = 0;

  @override
  void initState() {
    super.initState();

    _lastBusinessDate = getBusinessDate();

    loadData();

    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      final currentBusinessDate = getBusinessDate();

      if (currentBusinessDate != _lastBusinessDate) {
        _lastBusinessDate = currentBusinessDate;

        if (mounted) {
          loadData();
        }
      }
    });
  }

  Future<void> loadData() async {
    final businessDate = getBusinessDate();

    final start = businessDate.add(const Duration(hours: 4));
    final end = start.add(const Duration(days: 1));

    final activeData = await SupabaseService.client
        .from('orders')
        .select('total')
        .eq('status', 'Open');

    final completedData = await SupabaseService.client
        .from('orders')
        .select('total')
        .eq('status', 'Completed')
        .gte('created_at', start.toIso8601String())
        .lt('created_at', end.toIso8601String());

    activeOrders = List<Map<String, dynamic>>.from(activeData);
    completedOrders = List<Map<String, dynamic>>.from(completedData);

    currentRevenue = 0;
    dailyRevenue = 0;

    for (final order in activeOrders) {
      currentRevenue += (order['total'] as num?)?.toDouble() ?? 0;
    }

    for (final order in completedOrders) {
      dailyRevenue += (order['total'] as num?)?.toDouble() ?? 0;
    }

    averageOrder = completedOrders.isEmpty ? 0 : dailyRevenue / completedOrders.length;

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            children: [
              const Text(
                "حالة المطعم",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: const Text("الطلبات الحالية"),
                  trailing: Text(
                    activeOrders.length.toString(),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.table_restaurant),
                  title: const Text("الطاولات المشغولة"),
                  trailing: Text(
                    activeOrders.length.toString(),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text("الإيرادات الحالية"),
                  trailing: Text(
                    "${formatIQD(currentRevenue)} IQD",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "المبيعات اليومية",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.check_circle),
                  title: const Text("الطلبات المكتملة"),
                  trailing: Text(
                    completedOrders.length.toString(),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text("إيرادات اليوم"),
                  trailing: Text(
                    "${formatIQD(dailyRevenue)} IQD",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.analytics),
                  title: const Text("متوسط ​​الطلب"),
                  trailing: Text(
                    "${formatIQD(averageOrder)} IQD",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const SizedBox(height: 20),

              const SizedBox(height: 15),

              const Text(
                "الطلبات المكتملة",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: completedOrders.length,
                itemBuilder: (context, index) {
                  final order = completedOrders[index];

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.table_bar),
                      title: const Text("الطلبات المكتملة"),
                      subtitle: Text("${formatIQD((order['total'] as num).toDouble())} IQD"),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
