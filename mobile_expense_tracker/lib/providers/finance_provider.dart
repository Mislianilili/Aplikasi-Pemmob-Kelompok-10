import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/api_service.dart';

class FinanceProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  String? _errorMessage;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  double _totalIncome = 0;
  double _totalExpense = 0;
  double _balance = 0;
  List<dynamic> _expenseByCategory = [];
  List<TransactionModel> _recentTransactions = [];
  List<TransactionModel> _transactions = [];
  List<CategoryModel> _categories = [];
  List<BudgetModel> _budgets = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get balance => _balance;
  List<dynamic> get expenseByCategory => _expenseByCategory;
  List<TransactionModel> get recentTransactions => _recentTransactions.isNotEmpty
      ? _recentTransactions
      : _transactions.take(5).toList();
  List<TransactionModel> get transactions => _transactions;
  List<CategoryModel> get categories => _categories;
  List<BudgetModel> get budgets => _budgets;

  void setPeriod(int month, int year) {
    _selectedMonth = month;
    _selectedYear = year;
    loadAllData();
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    notifyListeners();

    await Future.wait([
      fetchDashboard(),
      fetchCategories(),
      fetchTransactions(),
      fetchBudgets(),
    ]);

    // Sinkronkan recentTransactions jika endpoint /dashboard tidak mengirimnya
    if (_recentTransactions.isEmpty && _transactions.isNotEmpty) {
      _recentTransactions = _transactions.take(5).toList();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchDashboard() async {
    try {
      final response = await _api.dio.get('/dashboard', queryParameters: {
        'month': _selectedMonth,
        'year': _selectedYear,
      });
      final data = response.data['data'];
      if (data is Map) {
        _totalIncome = ((data['total_income'] ?? 0) as num).toDouble();
        _totalExpense = ((data['total_expense'] ?? 0) as num).toDouble();
        _balance = ((data['balance'] ?? 0) as num).toDouble();
        _expenseByCategory = data['expense_by_category'] ?? [];

        final rawRecent = data['recent_transactions'] ?? data['recent'];
        if (rawRecent is List) {
          _recentTransactions = rawRecent
              .map((e) => TransactionModel.fromJson(e))
              .toList();
        } else {
          _recentTransactions = [];
        }
      }
    } catch (_) {}
  }

  Future<void> fetchCategories() async {
    try {
      final response = await _api.dio.get('/categories');
      _categories = (response.data['data'] as List)
          .map((e) => CategoryModel.fromJson(e))
          .toList();
    } catch (_) {}
  }

  Future<bool> addCategory(String name, String type, String icon) async {
    try {
      await _api.dio.post('/categories', data: {
        'name': name,
        'type': type,
        'icon': icon,
      });
      await fetchCategories();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    try {
      await _api.dio.delete('/categories/$id');
      await fetchCategories();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> fetchTransactions({
    String? type,
    int? categoryId,
    String? startDate,
    String? endDate,
  }) async {
    try {
      Map<String, dynamic> params = {};
      if (type != null && type.isNotEmpty) params['type'] = type;
      if (categoryId != null) params['category_id'] = categoryId;
      if (startDate != null && endDate != null) {
        params['start_date'] = startDate;
        params['end_date'] = endDate;
      } else {
        params['month'] = _selectedMonth;
        params['year'] = _selectedYear;
      }

      final response = await _api.dio.get('/transactions', queryParameters: params);
      _transactions = (response.data['data'] as List)
          .map((e) => TransactionModel.fromJson(e))
          .toList();

      // Jika sedang memuat semua transaksi tanpa filter, perbarui juga recentTransactions
      if ((type == null || type.isEmpty) &&
          categoryId == null &&
          startDate == null &&
          _recentTransactions.isEmpty) {
        _recentTransactions = _transactions.take(5).toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> saveTransaction({
    int? id,
    required int categoryId,
    required String type,
    String? merchantName,
    required double totalAmount,
    required String transactionDate,
    String? notes,
    bool isFromOcr = false,
    List<TransactionItemModel> items = const [],
  }) async {
    try {
      final payload = {
        'category_id': categoryId,
        'type': type,
        'merchant_name': merchantName,
        'total_amount': totalAmount,
        'transaction_date': transactionDate,
        'notes': notes,
        'is_from_ocr': isFromOcr,
        'items': items.map((e) => e.toJson()).toList(),
      };

      if (id == null) {
        await _api.dio.post('/transactions', data: payload);
      } else {
        await _api.dio.put('/transactions/$id', data: payload);
      }

      await loadAllData();
      return true;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        _errorMessage = data['message']?.toString() ?? 'Error ${e.response?.statusCode}';
      } else {
        _errorMessage = 'Gagal terhubung (${e.message})';
      }
      return false;
    }
  }

  Future<bool> deleteTransaction(int id) async {
    try {
      await _api.dio.delete('/transactions/$id');
      await loadAllData();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> fetchBudgets() async {
    try {
      final response = await _api.dio.get('/budgets', queryParameters: {
        'month': _selectedMonth,
        'year': _selectedYear,
      });
      _budgets = (response.data['data'] as List)
          .map((e) => BudgetModel.fromJson(e))
          .toList();
    } catch (_) {}
  }

  Future<bool> saveBudget(int categoryId, double amount) async {
    try {
      await _api.dio.post('/budgets', data: {
        'category_id': categoryId,
        'amount': amount,
        'month': _selectedMonth,
        'year': _selectedYear,
      });
      await fetchBudgets();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteBudget(int id) async {
    try {
      await _api.dio.delete('/budgets/$id');
      await fetchBudgets();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}