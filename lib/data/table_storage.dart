import '../models/table_model.dart';

class TableStorage {
  static List<TableModel> tables = List.generate(
    25,
    (index) => TableModel(
      tableNumber: index + 1,
    ),
  );
}