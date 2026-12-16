import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';

class TransactionFormScreen extends StatefulWidget {
  final TransactionModel? existingTransaction;
  final bool isFromOcr;
  final String? initialMerchant;
  final String? initialDate;
  final double? initialAmount;
  final int? initialCategoryId;
  final List<TransactionItemModel>? initialItems;
  final String? ocrRawText;

  const TransactionFormScreen({
    super.key,
    this.existingTransaction,
    this.isFromOcr = false,
    this.initialMerchant,
    this.initialDate,
    this.initialAmount,
    this.initialCategoryId,
    this.initialItems,
    this.ocrRawText,
  });

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _type;
  int? _selectedCategoryId;
  late TextEditingController _merchantController;
  late TextEditingController _amountController;
  late TextEditingController _dateController;
  late TextEditingController _notesController;
  List<TransactionItemModel> _items = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTransaction;

    _type = tx?.type ?? 'expense';
    _selectedCategoryId = tx?.categoryId ?? widget.initialCategoryId;
    _merchantController = TextEditingController(
      text: tx?.merchantName ?? widget.initialMerchant ?? '',
    );
    _amountController = TextEditingController(
      text: tx != null
          ? tx.totalAmount.toStringAsFixed(0)
          : (widget.initialAmount != null && widget.initialAmount! > 0
              ? widget.initialAmount!.toStringAsFixed(0)
              : ''),
    );
    _dateController = TextEditingController(
      text: tx?.transactionDate ??
          widget.initialDate ??
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _notesController = TextEditingController(text: tx?.notes ?? '');

    if (tx != null && tx.items.isNotEmpty) {
      _items = tx.items
          .map((e) => TransactionItemModel(
                itemName: e.itemName,
                quantity: e.quantity,
                price: e.price,
              ))
          .toList();
    } else if (widget.initialItems != null) {
      _items = List.from(widget.initialItems!);
    }
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addItemDialog() {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Item Belanja'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Barang'),
            ),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Jumlah (Qty)'),
            ),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final qty = int.tryParse(qtyCtrl.text) ?? 1;
              final price = double.tryParse(priceCtrl.text) ?? 0;
              if (name.isNotEmpty && price > 0) {
                setState(() {
                  _items.add(TransactionItemModel(
                    itemName: name,
                    quantity: qty,
                    price: price,
                  ));
                  final sum = _items.fold(
                      0.0, (prev, item) => prev + (item.price * item.quantity));
                  _amountController.text = sum.toStringAsFixed(0);
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final finance = Provider.of<FinanceProvider>(context, listen: false);
    final success = await finance.saveTransaction(
      id: widget.existingTransaction?.id,
      categoryId: _selectedCategoryId!,
      type: _type,
      merchantName: _merchantController.text.trim(),
      totalAmount: double.parse(_amountController.text),
      transactionDate: _dateController.text.trim(),
      notes: _notesController.text.trim(),
      isFromOcr: widget.existingTransaction?.isFromOcr ?? widget.isFromOcr,
      items: _items,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil disimpan')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan transaksi'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final filteredCategories =
        finance.categories.where((c) => c.type == _type).toList();

    if (_selectedCategoryId == null && filteredCategories.isNotEmpty) {
      _selectedCategoryId = filteredCategories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingTransaction != null
              ? 'Edit Transaksi'
              : (widget.isFromOcr ? 'Konfirmasi Hasil OCR' : 'Tambah Transaksi'),
        ),
        actions: [
          if (widget.existingTransaction != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                final ok = await finance
                    .deleteTransaction(widget.existingTransaction!.id);
                if (!context.mounted) return;
                if (ok) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (widget.isFromOcr)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Data diisi otomatis dari hasil scan struk. Silakan koreksi jika ada yang kurang tepat.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            // Pilihan Tipe: Pengeluaran / Pemasukan
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'expense',
                  label: Text('Pengeluaran'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: 'income',
                  label: Text('Pemasukan'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (val) {
                setState(() {
                  _type = val.first;
                  final cats =
                      finance.categories.where((c) => c.type == _type).toList();
                  _selectedCategoryId = cats.isNotEmpty ? cats.first.id : null;
                });
              },
            ),
            const SizedBox(height: 16),

            // Dropdown Kategori
            DropdownButtonFormField<int>(
              value: filteredCategories.any((c) => c.id == _selectedCategoryId)
                  ? _selectedCategoryId
                  : null,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: filteredCategories
                  .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
            const SizedBox(height: 16),

            // Nama Toko / Sumber
            TextFormField(
              controller: _merchantController,
              decoration: InputDecoration(
                labelText: _type == 'expense'
                    ? 'Nama Toko / Merchant'
                    : 'Sumber Pemasukan',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Total Nominal
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total Nominal (Rp)',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final val = double.tryParse(v ?? '');
                if (val == null || val <= 0) return 'Nominal harus lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Tanggal Transaksi
            TextFormField(
              controller: _dateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Tanggal Transaksi',
                suffixIcon: Icon(Icons.calendar_today),
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      DateTime.tryParse(_dateController.text) ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) {
                  _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
                }
              },
            ),
            const SizedBox(height: 16),

            // Catatan
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Rincian Item Struk
            if (_type == 'expense') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Rincian Item Belanja',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  TextButton.icon(
                    onPressed: _addItemDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Item'),
                  ),
                ],
              ),
              if (_items.isEmpty)
                const Text(
                  'Tidak ada rincian item.',
                  style: TextStyle(color: Colors.grey),
                )
              else
                ..._items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Card(
                    child: ListTile(
                      title: Text(item.itemName),
                      subtitle: Text('Qty: ${item.quantity} • Rp ${item.price.toStringAsFixed(0)}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => setState(() => _items.removeAt(idx)),
                      ),
                    ),
                  );
                }),
            ],

            if (widget.ocrRawText != null && widget.ocrRawText!.isNotEmpty) ...[
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Lihat Teks Mentah Hasil OCR'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      widget.ocrRawText!,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Simpan Transaksi',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}