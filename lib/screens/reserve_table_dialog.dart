import 'package:flutter/material.dart';

//import '../data/table_storage.dart';
import '../models/table_model.dart';

class ReserveTableDialog extends StatefulWidget {
  final TableModel table;

  const ReserveTableDialog({
    super.key,
    required this.table,
  });

  @override
  State<ReserveTableDialog> createState() =>
      _ReserveTableDialogState();
}

class _ReserveTableDialogState
    extends State<ReserveTableDialog> {

  final nameController = TextEditingController();

  final phoneController = TextEditingController();

  final guestController = TextEditingController();

  @override
  Widget build(BuildContext context) {

    return AlertDialog(

      title: Text(
        "Reserve Table ${widget.table.tableNumber}",
      ),

      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: "Customer Name",
            ),
          ),

          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: "Phone",
            ),
          ),

          TextField(
            controller: guestController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "Guests",
            ),
          ),

        ],
      ),

      actions: [

        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text("Cancel"),
        ),

        ElevatedButton(
          onPressed: () {

            widget.table.status =
                TableStatus.reserved;

            widget.table.reservedName =
                nameController.text;

            widget.table.reservedPhone =
                phoneController.text;

            widget.table.guests =
                int.tryParse(
                      guestController.text,
                    ) ??
                    0;

            widget.table.reservedTime =
                DateTime.now();

            Navigator.pop(context, true);
          },
          child: const Text("Reserve"),
        ),

      ],
    );
  }
}