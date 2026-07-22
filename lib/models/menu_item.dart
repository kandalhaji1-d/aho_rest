class MenuItem {
  String id;
  String name;
  double price;

  String category;
  String categoryId;

  int count;

  String imagePath;
  String imageUrl;

  MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.categoryId,
    required this.imagePath,
    required this.imageUrl,
    this.count = 0,
  });
}
