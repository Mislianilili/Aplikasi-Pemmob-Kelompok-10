class CategoryModel {
  final int id;
  final int? userId;
  final String name;
  final String type; // 'income' atau 'expense'
  final String icon;

  CategoryModel({
    required this.id,
    this.userId,
    required this.name,
    required this.type,
    required this.icon,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'],
      userId: json['user_id'],
      name: json['name'],
      type: json['type'],
      icon: json['icon'] ?? 'category',
    );
  }
}