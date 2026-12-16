<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class DashboardController extends ResourceController
{
    protected $format = 'json';

    public function index()
    {
        $userId = $this->request->authUser['id'];
        $month  = (int) ($this->request->getGet('month') ?? date('m'));
        $year   = (int) ($this->request->getGet('year') ?? date('Y'));
        $db     = \Config\Database::connect();

        // Total Pemasukan & Pengeluaran
        $incomeRow = $db->table('transactions')
            ->selectSum('total_amount')
            ->where(['user_id' => $userId, 'type' => 'income'])
            ->where('MONTH(transaction_date)', $month)
            ->where('YEAR(transaction_date)', $year)
            ->get()->getRowArray();

        $expenseRow = $db->table('transactions')
            ->selectSum('total_amount')
            ->where(['user_id' => $userId, 'type' => 'expense'])
            ->where('MONTH(transaction_date)', $month)
            ->where('YEAR(transaction_date)', $year)
            ->get()->getRowArray();

        $totalIncome  = (float) ($incomeRow['total_amount'] ?? 0);
        $totalExpense = (float) ($expenseRow['total_amount'] ?? 0);

        // Pengeluaran per Kategori untuk Pie Chart
        $expenseByCat = $db->table('transactions t')
            ->select('t.category_id, c.name as category_name, SUM(t.total_amount) as total')
            ->join('categories c', 'c.id = t.category_id')
            ->where(['t.user_id' => $userId, 't.type' => 'expense'])
            ->where('MONTH(t.transaction_date)', $month)
            ->where('YEAR(t.transaction_date)', $year)
            ->groupBy('t.category_id')
            ->get()->getResultArray();

        foreach ($expenseByCat as &$row) {
            $row['total'] = (float) $row['total'];
            $row['category'] = ['id' => (int) $row['category_id'], 'name' => $row['category_name']];
        }

        // 5 Transaksi Terbaru
        $recent = $db->table('transactions t')
            ->select('t.*, c.name as cat_name, c.type as cat_type, c.icon as cat_icon')
            ->join('categories c', 'c.id = t.category_id')
            ->where('t.user_id', $userId)
            ->where('MONTH(t.transaction_date)', $month)
            ->where('YEAR(t.transaction_date)', $year)
            ->orderBy('t.transaction_date', 'DESC')
            ->orderBy('t.id', 'DESC')
            ->limit(5)
            ->get()->getResultArray();

        foreach ($recent as &$tx) {
            $tx['id']           = (int) $tx['id'];
            $tx['category_id']  = (int) $tx['category_id'];
            $tx['total_amount'] = (float) $tx['total_amount'];
            $tx['is_from_ocr']  = (bool) $tx['is_from_ocr'];
            $tx['category']     = [
                'id'   => (int) $tx['category_id'],
                'name' => $tx['cat_name'],
                'type' => $tx['cat_type'],
                'icon' => $tx['cat_icon'],
            ];
            $tx['items'] = $db->table('transaction_items')
                ->where('transaction_id', $tx['id'])
                ->get()->getResultArray();
        }

        return $this->respond([
            'status' => true,
            'data'   => [
                'total_income'        => $totalIncome,
                'total_expense'       => $totalExpense,
                'balance'             => $totalIncome - $totalExpense,
                'expense_by_category' => $expenseByCat,
                'recent_transactions' => $recent,
            ],
        ]);
    }
}