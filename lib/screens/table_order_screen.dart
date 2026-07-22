import 'package:flutter/material.dart';
import 'menu_screen.dart';

class TableOrderScreen extends StatelessWidget {
  final int tableNumber;

  const TableOrderScreen({
    super.key,
    required this.tableNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Table $tableNumber"),
      ),

      body: Center(
        child: ElevatedButton(
        onPressed: () async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MenuScreen(
        tableNumber: tableNumber,
      ),
    ),
  );

  if (result == true) {
    Navigator.pop(context, true);
  }
},
          child: const Text("افتح المنیو"),
        ),
      ),
    );
  }
}