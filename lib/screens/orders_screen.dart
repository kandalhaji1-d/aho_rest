import 'package:flutter/material.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {

  String formatIQD(num amount) {
  return amount.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
}

  List<Map<String, dynamic>> items = [
    {"name": "Pizza", "price": 12, "count": 0},
    {"name": "Burger", "price": 8, "count": 0},
    {"name": "Kebab", "price": 10, "count": 0},
    {"name": "Chicken", "price": 9, "count": 0},
    {"name": "Steak", "price": 15, "count": 0},

    {"name": "Pepsi", "price": 2, "count": 0},
    {"name": "Cola", "price": 2, "count": 0},
    {"name": "Juice", "price": 3, "count": 0},

    {"name": "Apple Hookah", "price": 10, "count": 0},
    {"name": "Mint Hookah", "price": 10, "count": 0},
  ];

  @override
  Widget build(BuildContext context) {

    double total = 0;

    for (var item in items) {
      total += item["price"] * item["count"];
    }

    return Scaffold(
      body: Column(
        children: [

          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ListTile(

                    title: Text(items[index]["name"]),

                    subtitle:
                        Text("\$${items[index]["price"]}"),

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: () {

                            setState(() {

                              if (items[index]["count"] > 0) {
                                items[index]["count"]--;
                              }

                            });

                          },
                        ),

                        Text(
                          items[index]["count"].toString(),
                        ),

                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () {

                            setState(() {
                              items[index]["count"]++;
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

          Container(
            padding: const EdgeInsets.all(15),
            color: Colors.orange.shade100,
            child: Column(
              children: [

                Text(
                  "Total: ${formatIQD(total)} IQD",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {},
                    child: const Text("Submit Order"),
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