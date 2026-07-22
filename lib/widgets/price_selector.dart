import 'package:flutter/material.dart';

class PriceSelector extends StatelessWidget {
  final String title;
  final double price;
  final int count;

  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const PriceSelector({
    super.key,
    required this.title,
    required this.price,
    required this.count,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  "${price.toStringAsFixed(0)} IQD",
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: count > 0 ? onRemove : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),

          SizedBox(
            width: 35,
            child: Center(
              child: Text(
                count.toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          IconButton(onPressed: onAdd, icon: const Icon(Icons.add_circle)),
        ],
      ),
    );
  }
}
