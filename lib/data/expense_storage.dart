import '../models/expense.dart';
import '../models/expense_category.dart';

class ExpenseStorage {
  /// Categories
  static List<ExpenseCategory> categories = [
    ExpenseCategory(name: "Food"),
    ExpenseCategory(name: "Utilities"),
    ExpenseCategory(name: "Salary"),
  ];

  /// Expenses
  static List<Expense> expenses = [];

  /// Add Category
  static void addCategory(String name) {
    categories.add(
      ExpenseCategory(name: name),
    );
  }

  /// Delete Category
  static void removeCategory(int index) {
    categories.removeAt(index);
  }

  /// Add Expense
  static void addExpense(Expense expense) {
    expenses.add(expense);
  }

  /// Delete Expense
  static void removeExpense(int index) {
    expenses.removeAt(index);
  }
  static void updateExpense(
  int index,
  Expense expense,
) {
  expenses[index] = expense;
}
}