<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class BudgetController extends ResourceController
{
    protected $format = 'json';

    public function index()
    {
        $userId = $this->request->authUser['id'];
        $month  = (int) ($this->request->getGet('month') ?? date('m'));
        $year   = (int) ($this->request->getGet('year') ?? date('Y'));
        $db     = \Config\Database::connect();

        $budgets = $db->table('budgets b')
            ->select('b.*, c.name as cat_name, c.type as cat_type, c.icon as cat_icon')
            ->join('categories c', 'c.id = b.category_id')
            ->where(['b.user_id' => $userId, 'b.month' => $month, 'b.year' => $year])
            ->get()->getResultArray();

        foreach ($budgets as &$b) {
            $spentRow = $db->table('transactions')
                ->selectSum('total_amount')
                ->where([
                    'user_id'     => $userId,
                    'category_id' => $b['category_id'],
                    'type'        => 'expense',
                ])
                ->where('MONTH(transaction_date)', $month)
                ->where('YEAR(transaction_date)', $year)
                ->get()->getRowArray();

            $amount    = (float) $b['amount'];
            $spent     = (float) ($spentRow['total_amount'] ?? 0);
            $remaining = $amount - $spent;
            $percent   = $amount > 0 ? round(($spent / $amount) * 100, 1) : 0;

            $b['id']          = (int) $b['id'];
            $b['category_id'] = (int) $b['category_id'];
            $b['amount']      = $amount;
            $b['month']       = (int) $b['month'];
            $b['year']        = (int) $b['year'];
            $b['spent']       = $spent;
            $b['remaining']   = $remaining;
            $b['percentage']  = $percent;
            $b['category']    = [
                'id'   => (int) $b['category_id'],
                'name' => $b['cat_name'],
                'type' => $b['cat_type'],
                'icon' => $b['cat_icon'],
            ];
        }

        return $this->respond(['status' => true, 'data' => $budgets]);
    }

    public function create()
    {
        $userId = $this->request->authUser['id'];
        $data   = $this->request->getJSON(true);
        $db     = \Config\Database::connect();

        $existing = $db->table('budgets')->where([
            'user_id'     => $userId,
            'category_id' => $data['category_id'],
            'month'       => $data['month'],
            'year'        => $data['year'],
        ])->get()->getRowArray();

        if ($existing) {
            $db->table('budgets')->where('id', $existing['id'])->update([
                'amount'     => $data['amount'],
                'updated_at' => date('Y-m-d H:i:s'),
            ]);
        } else {
            $db->table('budgets')->insert([
                'user_id'     => $userId,
                'category_id' => $data['category_id'],
                'amount'      => $data['amount'],
                'month'       => $data['month'],
                'year'        => $data['year'],
                'created_at'  => date('Y-m-d H:i:s'),
            ]);
        }

        return $this->respondCreated(['status' => true, 'message' => 'Anggaran berhasil disimpan']);
    }

    public function delete($id = null)
    {
        $userId = $this->request->authUser['id'];
        $db     = \Config\Database::connect();

        $db->table('budgets')->where(['id' => $id, 'user_id' => $userId])->delete();
        return $this->respond(['status' => true, 'message' => 'Anggaran dihapus']);
    }
}