import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  String _formatRupiah(double amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  void _showAddBudgetDialog(BuildContext context, FinanceProvider finance) {
    final expenseCategories =
        finance.categories.where((c) => c.type == 'expense').toList();
    int? selectedCatId =
        expenseCategories.isNotEmpty ? expenseCategories.first.id : null;
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Atur Anggaran Kategori'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedCatId,
                decoration: const InputDecoration(
                  labelText: 'Kategori Pengeluaran',
                  border: OutlineInputBorder(),
                ),
                items: expenseCategories
                    .map((c) =>
                        DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedCatId = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Batas Anggaran (Rp)',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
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
                final amount = double.tryParse(amountController.text) ?? 0;
                if (selectedCatId != null && amount > 0) {
                  await finance.saveBudget(selectedCatId!, amount);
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

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anggaran Bulanan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Tambah / Ubah Anggaran',
            onPressed: () => _showAddBudgetDialog(context, finance),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.fetchBudgets(),
        child: finance.budgets.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Belum ada target anggaran bulan ini'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _showAddBudgetDialog(context, finance),
                      icon: const Icon(Icons.add),
                      label: const Text('Buat Anggaran'),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: finance.budgets.length,
                itemBuilder: (context, index) {
                  final b = finance.budgets[index];
                  final ratio =
                      b.amount > 0 ? (b.spent / b.amount).clamp(0.0, 1.0) : 0.0;
                  final isOver = b.spent > b.amount;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                b.category?.name ?? 'Kategori',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: () => finance.deleteBudget(b.id),
                              ),
                            ],
                          ),
                          LinearProgressIndicator(
                            value: ratio,
                            minHeight: 10,
                            borderRadius: BorderRadius.circular(8),
                            color: isOver
                                ? Colors.red
                                : (ratio > 0.8 ? Colors.orange : Colors.teal),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Terpakai: ${_formatRupiah(b.spent)}'),
                              Text('Batas: ${_formatRupiah(b.amount)}'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isOver
                                ? 'Melebihi anggaran sebesar ${_formatRupiah(b.spent - b.amount)}!'
                                : 'Sisa anggaran: ${_formatRupiah(b.remaining)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isOver ? Colors.red : Colors.teal.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}