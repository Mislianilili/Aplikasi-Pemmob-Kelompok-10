import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import 'transaction_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _formatRupiah(double amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final auth = context.watch<AuthProvider>();
    final userName = auth.user?['name'] ?? 'Pengguna';

    // Palet warna grafik selaras dengan Biru Periwinkle, Peach & Terracotta
    final List<Color> chartColors = [
      const Color(0xFF6B8CE8),
      const Color(0xFFF3B36B),
      const Color(0xFFE67A6E),
      const Color(0xFF56C2A6),
      const Color(0xFF9B7EDE),
      const Color(0xFF4BA3E3),
      const Color(0xFFE5989B),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 74,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Smart Expense Tracker',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Halo, $userName',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _pickPeriod(context, finance),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B8CE8).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month,
                        size: 16,
                        color: Color(0xFF6B8CE8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('MMM yyyy').format(
                          DateTime(
                            finance.selectedYear,
                            finance.selectedMonth,
                          ),
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xFF6B8CE8),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: Color(0xFF6B8CE8),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.loadAllData(),
        child: finance.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  // Kartu Saldo Utama (Gradasi Biru Periwinkle)
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6B8CE8), Color(0xFF5375D6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6B8CE8).withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sisa Saldo Bulan Ini',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatRupiah(finance.balance),
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _summaryTile(
                                  icon: Icons.arrow_downward,
                                  badgeColor: const Color(0xFFA7F3D0),
                                  iconColor: const Color(0xFF065F46),
                                  label: 'Pemasukan',
                                  value: _formatRupiah(finance.totalIncome),
                                ),
                              ),
                              Expanded(
                                child: _summaryTile(
                                  icon: Icons.arrow_upward,
                                  badgeColor: const Color(0xFFFECACA),
                                  iconColor: const Color(0xFF991B1B),
                                  label: 'Pengeluaran',
                                  value: _formatRupiah(finance.totalExpense),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Grafik Pengeluaran per Kategori
                  const Text(
                    'Pengeluaran per Kategori',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (finance.expenseByCategory.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Belum ada data pengeluaran bulan ini'),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 180,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 36,
                                  sections: List.generate(
                                    finance.expenseByCategory.length,
                                    (index) {
                                      final item =
                                          finance.expenseByCategory[index];
                                      final total =
                                          (item['total'] as num).toDouble();
                                      return PieChartSectionData(
                                        color: chartColors[
                                            index % chartColors.length],
                                        value: total,
                                        title: '',
                                        radius: 45,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(
                              finance.expenseByCategory.length,
                              (index) {
                                final item = finance.expenseByCategory[index];
                                final name = item['category']?['name'] ??
                                    item['category_name'] ??
                                    'Kategori';
                                final total = (item['total'] as num).toDouble();
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          color: chartColors[
                                              index % chartColors.length],
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(name)),
                                      Text(
                                        _formatRupiah(total),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),

                  // Transaksi Terakhir (1 Card dengan batas garis Divider)
                  const Text(
                    'Transaksi Terbaru',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (finance.recentTransactions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('Belum ada transaksi')),
                      ),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: finance.recentTransactions.length,
                        separatorBuilder: (context, index) => Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 16,
                          color: Colors.grey.shade200,
                        ),
                        itemBuilder: (context, index) {
                          final tx = finance.recentTransactions[index];
                          final isExpense = tx.type == 'expense';

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isExpense
                                  ? const Color(0xFFFFEFEA)
                                  : const Color(0xFFEAF7F0),
                              child: Icon(
                                tx.isFromOcr
                                    ? Icons.document_scanner
                                    : (isExpense
                                        ? Icons.shopping_bag
                                        : Icons.wallet),
                                color: isExpense
                                    ? const Color(0xFFE67A6E)
                                    : const Color(0xFF2E9E6B),
                              ),
                            ),
                            title: Text(
                              tx.merchantName?.isNotEmpty == true
                                  ? tx.merchantName!
                                  : (tx.category?.name ?? 'Transaksi'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${tx.category?.name ?? '-'} • ${tx.transactionDate}${tx.isFromOcr ? ' • OCR' : ''}',
                            ),
                            trailing: Text(
                              '${isExpense ? '-' : '+'} ${_formatRupiah(tx.totalAmount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isExpense
                                    ? const Color(0xFFD9534F)
                                    : const Color(0xFF2E9E6B),
                              ),
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TransactionFormScreen(
                                    existingTransaction: tx),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 88),
                ],
              ),
      ),
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required Color badgeColor,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: badgeColor,
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickPeriod(
      BuildContext context, FinanceProvider finance) async {
    int tempMonth = finance.selectedMonth;
    int tempYear = finance.selectedYear;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Pilih Bulan & Tahun'),
          content: Row(
            children: [
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: tempMonth,
                  items: List.generate(12, (i) {
                    final m = i + 1;
                    return DropdownMenuItem(
                      value: m,
                      child: Text(DateFormat('MMMM').format(DateTime(2025, m))),
                    );
                  }),
                  onChanged: (v) => setDialogState(() => tempMonth = v!),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: tempYear,
                items: List.generate(5, (i) {
                  final y = DateTime.now().year - 2 + i;
                  return DropdownMenuItem(value: y, child: Text('$y'));
                }),
                onChanged: (v) => setDialogState(() => tempYear = v!),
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
                finance.setPeriod(tempMonth, tempYear);
                Navigator.pop(ctx);
              },
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
  }
}