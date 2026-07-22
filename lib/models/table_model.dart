enum TableStatus {
  empty,
  reserved,
  occupied,
}

class TableModel {
  int tableNumber;
  TableStatus status;

  String reservedName;
  String reservedPhone;

  int guests;

  DateTime? reservedTime;

  TableModel({
    required this.tableNumber,
    this.status = TableStatus.empty,
    this.reservedName = "",
    this.reservedPhone = "",
    this.guests = 0,
    this.reservedTime,
  });
}