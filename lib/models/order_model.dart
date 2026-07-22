class OrderModel {
  final int tableNumber;

  List<Map<String, dynamic>> items;
  double total;

  OrderModel({
    required this.tableNumber,
    required this.items,
    required this.total,
  });
}