import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color _primary = Color(0xFF6B8CE8);
  static const Color _danger = Color(0xFFD9534F);
  static const Color _income = Color(0xFF2E9E6B);

  String _rupiah(double value) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(value);

  String _joinedDate(dynamic raw) {
    if (raw == null) return '-';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return '-';
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${parsed.day} ${bulan[parsed.month - 1]} ${parsed.year}';
  }

  String _periodLabel(int month, int year) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${bulan[month - 1]} $year';
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah kamu yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.account_balance_wallet_rounded, color: _primary),
            SizedBox(width: 10),
            Expanded(child: Text('Smart Expense Tracker')),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versi 1.0.0'),
            SizedBox(height: 12),
            Text(
              'Aplikasi manajemen keuangan pribadi dengan kategori '
              'pengeluaran, anggaran, dan pemindaian struk (OCR).',
            ),
            SizedBox(height: 12),
            Text(
              'Kelompok 10 - Pemrograman Mobile',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final finance = context.watch<FinanceProvider>();
    final Map<String, dynamic>? user = auth.user;

    final String userName = user?['name']?.toString() ?? 'Pengguna';
    final String userEmail = user?['email']?.toString() ?? '-';
    final String initial = userName.isNotEmpty
        ? userName[0].toUpperCase()
        : '?';
    final String joined = _joinedDate(user?['created_at']);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profil Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            children: [
              // ===== Header: avatar inisial, nama, email =====
              CircleAvatar(
                radius: 44,
                backgroundColor: _primary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                userEmail,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),

              // ===== Statistik akun =====
              Row(
                children: [
                  _StatTile(
                    icon: Icons.receipt_long_outlined,
                    value: '${finance.transactions.length}',
                    label: 'Transaksi',
                  ),
                  const SizedBox(width: 10),
                  _StatTile(
                    icon: Icons.category_outlined,
                    value: '${finance.categories.length}',
                    label: 'Kategori',
                  ),
                  const SizedBox(width: 10),
                  _StatTile(
                    icon: Icons.pie_chart_outline,
                    value: '${finance.budgets.length}',
                    label: 'Anggaran',
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ===== Ringkasan bulan ini =====
              _SectionCard(
                title:
                    'Ringkasan ${_periodLabel(finance.selectedMonth, finance.selectedYear)}',
                children: [
                  _InfoRow(
                    icon: Icons.south_west_rounded,
                    color: _income,
                    label: 'Pemasukan',
                    value: _rupiah(finance.totalIncome),
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.north_east_rounded,
                    color: _danger,
                    label: 'Pengeluaran',
                    value: _rupiah(finance.totalExpense),
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.account_balance_wallet_outlined,
                    color: _primary,
                    label: 'Saldo',
                    value: _rupiah(finance.balance),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ===== Informasi akun =====
              _SectionCard(
                title: 'Informasi Akun',
                children: [
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    color: _primary,
                    label: 'Nama Lengkap',
                    value: userName,
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.email_outlined,
                    color: _primary,
                    label: 'Alamat Email',
                    value: userEmail,
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.event_outlined,
                    color: _primary,
                    label: 'Bergabung Sejak',
                    value: joined,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ===== Menu lainnya =====
              _SectionCard(
                title: 'Lainnya',
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline, color: _primary),
                    title: const Text('Tentang Aplikasi'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showAbout(context),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.verified_outlined, color: _primary),
                    title: Text('Versi Aplikasi'),
                    trailing: Text('1.0.0'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ===== Tombol keluar =====
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _danger,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _confirmLogout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: ProfileScreen._primary),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
