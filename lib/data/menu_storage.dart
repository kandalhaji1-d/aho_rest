import '../models/menu_item.dart';
import '../models/menu_category.dart';

class MenuStorage {
  static List<MenuCategory> categories = [

  MenuCategory(name: "Food"),

  MenuCategory(name: "Drinks"),

  MenuCategory(name: "Shisha"),

];

  static List<MenuItem> items = [

 MenuItem(
  id: "1",
  name: "Pizza",
  price: 12,
  category: "Food",
  categoryId: "",
  imagePath: "",
  imageUrl: "",
),

MenuItem(
  id: "2",
  name: "Burger",
  price: 8,
  category: "Food",
  categoryId: "",
  imagePath: "",
  imageUrl: "",
),

MenuItem(
  id: "3",
  name: "Pepsi",
  price: 2,
  category: "Drink",
  categoryId: "",
  imagePath: "",
  imageUrl: "",
),

MenuItem(
  id: "4",
  name: "Apple Hookah",
  price: 10,
  category: "Hookah",
  categoryId: "",
  imagePath: "",
  imageUrl: "",
),

  ];

  static void addItem(MenuItem food) {
    items.add(food);
  }

  static void removeItem(int index) {
    items.removeAt(index);
  }
  static void updateItem(
  int index,
  String name,
  double price,
) {
  items[index].name = name;
  items[index].price = price;
}
}