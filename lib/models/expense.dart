import 'expense_category.dart';

class Expense {
  String description;
  double amount;
  DateTime date;
  ExpenseCategory category;

  Expense({
    required this.description,
    required this.amount,
    required this.date,
    required this.category,
  });
}