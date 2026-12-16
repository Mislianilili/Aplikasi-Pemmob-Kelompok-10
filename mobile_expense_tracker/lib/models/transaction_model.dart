import 'category_model.dart';

class TransactionItemModel {
  final int? id;
  String itemName;
  int quantity;
  double price;

  TransactionItemModel({
    this.id,
    required this.itemName,
    this.quantity = 1,
    required this.price,
  });

  factory TransactionItemModel.fromJson(Map<String, dynamic> json) {
    return TransactionItemModel(
      id: json['id'],
      itemName: json['item_name'] ?? '',
      quantity: json['quantity'] ?? 1,
      price: (json['price'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'item_name': itemName,
      'quantity': quantity,
      'price': price,
    };
  }
}

class TransactionModel {
  final int id;
  final int categoryId;
  final String type;
  final String? merchantName;
  final double totalAmount;
  final String transactionDate;
  final String? notes;
  final bool isFromOcr;
  final CategoryModel? category;
  final List<TransactionItemModel> items;

  TransactionModel({
    required this.id,
    required this.categoryId,
    required this.type,
    this.merchantName,
    required this.totalAmount,
    required this.transactionDate,
    this.notes,
    this.isFromOcr = false,
    this.category,
    this.items = const [],
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    var itemsList = <TransactionItemModel>[];
    if (json['items'] != null) {
      itemsList = (json['items'] as List)
          .map((i) => TransactionItemModel.fromJson(i))
          .toList();
    }

    return TransactionModel(
      id: json['id'],
      categoryId: json['category_id'],
      type: json['type'],
      merchantName: json['merchant_name'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      transactionDate: json['transaction_date'],
      notes: json['notes'],
      isFromOcr: json['is_from_ocr'] == true || json['is_from_ocr'] == 1,
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'])
          : null,
      items: itemsList,
    );
  }
}