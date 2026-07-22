import 'package:flutter/material.dart';

import 'user_accounts_screen.dart';
import 'expenses_screen.dart';
import '../services/printer_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.people),
            title: const Text("حساب مستخدم"),
            subtitle: const Text("إدارة مستخدمي المطعم"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserAccountsScreen()),
              );
            },
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.restaurant),
            title: const Text("معلومات عن المطعم"),
            subtitle: const Text("اسم المطعم وشعاره ورقم هاتفه"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {},
          ),
        ),

        ElevatedButton.icon(
  onPressed: () async {
    await PrinterService.testPrint();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Print Sent"),
      ),
    );
  },
  icon: const Icon(Icons.print),
  label: const Text("طابعة اختبار"),
),

        

        Card(
          child: ListTile(
            leading: const Icon(Icons.attach_money),
            title: const Text("تقارير المبيعات"),
            subtitle: const Text("يومي وشهري"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {},
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.money_off),
            title: const Text("المصاريف"),
            subtitle: const Text("مصاريف المطعم"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpensesScreen()),
              );
            },
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.print),
            title: const Text("إعدادات الطابعة"),
            subtitle: const Text("مطبخ، مشروبات، وشيشة"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {},
          ),
        ),
      ],
    );
  }
}
