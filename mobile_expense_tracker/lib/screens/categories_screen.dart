import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  void _showAddCategoryDialog(
    BuildContext context,
    FinanceProvider finance, {
    String initialType = 'expense',
  }) {
    final nameController = TextEditingController();
    String selectedType = initialType;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Kategori Kustom'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(
                  labelText: 'Tipe',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
                  DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                ],
                onChanged: (v) => setDialogState(() => selectedType = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isNotEmpty) {
                  await finance.addCategory(name, selectedType, 'category');
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    FinanceProvider finance,
    int categoryId,
    String categoryName,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori?'),
        content: Text(
          'Kategori "$categoryName" akan dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await finance.deleteCategory(categoryId);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final expenseCategories =
        finance.categories.where((c) => c.type == 'expense').toList();
    final incomeCategories =
        finance.categories.where((c) => c.type == 'income').toList();

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (tabContext) => Scaffold(
          appBar: AppBar(
            title: const Text(
              'Kategori Transaksi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton.filledTonal(
                  icon: const Icon(Icons.add),
                  tooltip: 'Tambah Kategori',
                  onPressed: () {
                    final tabIndex =
                        DefaultTabController.of(tabContext).index;
                    _showAddCategoryDialog(
                      context,
                      finance,
                      initialType: tabIndex == 0 ? 'expense' : 'income',
                    );
                  },
                ),
              ),
            ],
            bottom: TabBar(
              indicatorColor: const Color(0xFF6B8CE8),
              labelColor: const Color(0xFF6B8CE8),
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: [
                Tab(text: 'Pengeluaran (${expenseCategories.length})'),
                Tab(text: 'Pemasukan (${incomeCategories.length})'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildCategoryList(
                context: context,
                finance: finance,
                categories: expenseCategories,
                isExpense: true,
              ),
              _buildCategoryList(
                context: context,
                finance: finance,
                categories: incomeCategories,
                isExpense: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryList({
    required BuildContext context,
    required FinanceProvider finance,
    required List<dynamic> categories,
    required bool isExpense,
  }) {
    if (categories.isEmpty) {
      return Center(
        child: Text(
          isExpense
              ? 'Belum ada kategori pengeluaran'
              : 'Belum ada kategori pemasukan',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final isCustom = cat.userId != null;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isExpense
                  ? const Color(0xFFFFEFEA)
                  : const Color(0xFFEAF7F0),
              child: Icon(
                isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                color: isExpense
                    ? const Color(0xFFE67A6E)
                    : const Color(0xFF2E9E6B),
              ),
            ),
            title: Text(
              cat.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              isCustom ? 'Kategori Kustom' : 'Bawaan Sistem',
              style: TextStyle(
                fontSize: 12,
                color: isCustom
                    ? const Color(0xFF6B8CE8)
                    : Colors.grey.shade600,
              ),
            ),
            trailing: isCustom
                ? IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Color(0xFFD9534F),
                    ),
                    tooltip: 'Hapus Kategori',
                    onPressed: () =>
                        _confirmDelete(context, finance, cat.id, cat.name),
                  )
                : Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: Colors.grey.shade400,
                  ),
          ),
        );
      },
    );
  }
}