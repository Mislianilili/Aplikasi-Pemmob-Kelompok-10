import 'category_model.dart';

class BudgetModel {
  final int id;
  final int categoryId;
  final double amount;
  final int month;
  final int year;
  final double spent;
  final double remaining;
  final double percentage;
  final CategoryModel? category;

  BudgetModel({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.month,
    required this.year,
    this.spent = 0,
    this.remaining = 0,
    this.percentage = 0,
    this.category,
  });

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: json['id'],
      categoryId: json['category_id'],
      amount: (json['amount'] as num).toDouble(),
      month: json['month'],
      year: json['year'],
      spent: json['spent'] != null ? (json['spent'] as num).toDouble() : 0,
      remaining: json['remaining'] != null ? (json['remaining'] as num).toDouble() : 0,
      percentage: json['percentage'] != null ? (json['percentage'] as num).toDouble() : 0,
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'])
          : null,
    );
  }
}