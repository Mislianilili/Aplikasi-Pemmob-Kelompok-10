import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  @override
  void initState() {
    super.initState();
    // Pastikan semua transaksi bulan aktif termuat agar bisa difilter per tab geser
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().fetchTransactions();
    });
  }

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
    final allTransactions = finance.transactions;
    final expenseTransactions =
        allTransactions.where((tx) => tx.type == 'expense').toList();
    final incomeTransactions =
        allTransactions.where((tx) => tx.type == 'income').toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Riwayat Transaksi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 6),
            indicatorColor: const Color(0xFF6B8CE8),
            labelColor: const Color(0xFF6B8CE8),
            unselectedLabelColor: Colors.grey.shade600,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
            tabs: [
              Tab(text: 'Semua (${allTransactions.length})'),
              Tab(text: 'Pengeluaran (${expenseTransactions.length})'),
              Tab(text: 'Pemasukan (${incomeTransactions.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTransactionList(
              context: context,
              finance: finance,
              transactions: allTransactions,
              emptyMessage: 'Belum ada transaksi bulan ini',
            ),
            _buildTransactionList(
              context: context,
              finance: finance,
              transactions: expenseTransactions,
              emptyMessage: 'Belum ada pengeluaran bulan ini',
            ),
            _buildTransactionList(
              context: context,
              finance: finance,
              transactions: incomeTransactions,
              emptyMessage: 'Belum ada pemasukan bulan ini',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList({
    required BuildContext context,
    required FinanceProvider finance,
    required List<dynamic> transactions,
    required String emptyMessage,
  }) {
    return RefreshIndicator(
      onRefresh: () => finance.fetchTransactions(),
      child: transactions.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.55,
                  child: Center(
                    child: Text(
                      emptyMessage,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final tx = transactions[index];
                final isExpense = tx.type == 'expense';

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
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
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${tx.category?.name ?? '-'} • ${tx.transactionDate}'
                      '${tx.items.isNotEmpty ? ' • ${tx.items.length} item' : ''}',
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
                        builder: (_) =>
                            TransactionFormScreen(existingTransaction: tx),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}