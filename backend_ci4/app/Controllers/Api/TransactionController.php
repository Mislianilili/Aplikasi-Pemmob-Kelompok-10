<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class TransactionController extends ResourceController
{
    protected $format = 'json';

    public function index()
    {
        $userId    = $this->request->authUser['id'];
        $type      = $this->request->getGet('type');
        $catId     = $this->request->getGet('category_id');
        $startDate = $this->request->getGet('start_date');
        $endDate   = $this->request->getGet('end_date');
        $month     = $this->request->getGet('month');
        $year      = $this->request->getGet('year');

        $db      = \Config\Database::connect();
        $builder = $db->table('transactions t')
            ->select('t.*, c.name as cat_name, c.type as cat_type, c.icon as cat_icon')
            ->join('categories c', 'c.id = t.category_id')
            ->where('t.user_id', $userId);

        if (!empty($type)) {
            $builder->where('t.type', $type);
        }
        if (!empty($catId)) {
            $builder->where('t.category_id', $catId);
        }
        if (!empty($startDate) && !empty($endDate)) {
            $builder->where('t.transaction_date >=', $startDate)
                    ->where('t.transaction_date <=', $endDate);
        } elseif (!empty($month) && !empty($year)) {
            $builder->where('MONTH(t.transaction_date)', (int) $month)
                    ->where('YEAR(t.transaction_date)', (int) $year);
        }

        $rows = $builder->orderBy('t.transaction_date', 'DESC')
                        ->orderBy('t.id', 'DESC')
                        ->get()->getResultArray();

        foreach ($rows as &$tx) {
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

            $items = $db->table('transaction_items')->where('transaction_id', $tx['id'])->get()->getResultArray();
            foreach ($items as &$item) {
                $item['id']       = (int) $item['id'];
                $item['quantity'] = (int) $item['quantity'];
                $item['price']    = (float) $item['price'];
            }
            $tx['items'] = $items;
        }

        return $this->respond(['status' => true, 'data' => $rows]);
    }

    public function create()
    {
        $userId = $this->request->authUser['id'];
        $data   = $this->request->getJSON(true);
        $db     = \Config\Database::connect();

        $db->transStart();
        $db->table('transactions')->insert([
            'user_id'          => $userId,
            'category_id'      => $data['category_id'],
            'type'             => $data['type'],
            'merchant_name'    => $data['merchant_name'] ?? null,
            'total_amount'     => $data['total_amount'],
            'transaction_date' => $data['transaction_date'],
            'notes'            => $data['notes'] ?? null,
            'is_from_ocr'      => !empty($data['is_from_ocr']) ? 1 : 0,
            'created_at'       => date('Y-m-d H:i:s'),
        ]);

        $txId = $db->insertID();

        if (!empty($data['items']) && is_array($data['items'])) {
            foreach ($data['items'] as $item) {
                $db->table('transaction_items')->insert([
                    'transaction_id' => $txId,
                    'item_name'      => $item['item_name'],
                    'quantity'       => $item['quantity'] ?? 1,
                    'price'          => $item['price'],
                ]);
            }
        }
        $db->transComplete();

        return $this->respondCreated(['status' => true, 'message' => 'Transaksi berhasil disimpan']);
    }

    public function update($id = null)
    {
        $userId = $this->request->authUser['id'];
        $data   = $this->request->getJSON(true);
        $db     = \Config\Database::connect();

        $db->transStart();
        $db->table('transactions')->where(['id' => $id, 'user_id' => $userId])->update([
            'category_id'      => $data['category_id'],
            'type'             => $data['type'],
            'merchant_name'    => $data['merchant_name'] ?? null,
            'total_amount'     => $data['total_amount'],
            'transaction_date' => $data['transaction_date'],
            'notes'            => $data['notes'] ?? null,
            'updated_at'       => date('Y-m-d H:i:s'),
        ]);

        $db->table('transaction_items')->where('transaction_id', $id)->delete();
        if (!empty($data['items']) && is_array($data['items'])) {
            foreach ($data['items'] as $item) {
                $db->table('transaction_items')->insert([
                    'transaction_id' => $id,
                    'item_name'      => $item['item_name'],
                    'quantity'       => $item['quantity'] ?? 1,
                    'price'          => $item['price'],
                ]);
            }
        }
        $db->transComplete();

        return $this->respond(['status' => true, 'message' => 'Transaksi berhasil diperbarui']);
    }

    public function delete($id = null)
    {
        $userId = $this->request->authUser['id'];
        $db     = \Config\Database::connect();

        $db->table('transactions')->where(['id' => $id, 'user_id' => $userId])->delete();
        return $this->respond(['status' => true, 'message' => 'Transaksi dihapus']);
    }
}