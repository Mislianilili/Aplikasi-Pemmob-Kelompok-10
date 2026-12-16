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
        $data   = $this->readPayload();
        $db     = \Config\Database::connect();

        $error = $this->validatePayload($data, $db, $userId);
        if ($error !== null) {
            return $error;
        }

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
        $this->saveItems($db, $txId, $data['items'] ?? []);
        $db->transComplete();

        if ($db->transStatus() === false) {
            return $this->failServerError('Transaksi gagal disimpan');
        }

        return $this->respondCreated(['status' => true, 'message' => 'Transaksi berhasil disimpan']);
    }

    public function update($id = null)
    {
        $userId = $this->request->authUser['id'];
        $data   = $this->readPayload();
        $db     = \Config\Database::connect();

        // Pastikan transaksi ini milik pengguna yang sedang login
        $owned = $db->table('transactions')->where(['id' => $id, 'user_id' => $userId])->get()->getRowArray();
        if (!$owned) {
            return $this->failNotFound('Transaksi tidak ditemukan');
        }

        $error = $this->validatePayload($data, $db, $userId);
        if ($error !== null) {
            return $error;
        }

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
        $this->saveItems($db, $id, $data['items'] ?? []);
        $db->transComplete();

        if ($db->transStatus() === false) {
            return $this->failServerError('Transaksi gagal diperbarui');
        }

        return $this->respond(['status' => true, 'message' => 'Transaksi berhasil diperbarui']);
    }

    public function delete($id = null)
    {
        $userId = $this->request->authUser['id'];
        $db     = \Config\Database::connect();

        $db->table('transactions')->where(['id' => $id, 'user_id' => $userId])->delete();
        if ($db->affectedRows() === 0) {
            return $this->failNotFound('Transaksi tidak ditemukan');
        }

        return $this->respond(['status' => true, 'message' => 'Transaksi dihapus']);
    }

    /** Membaca body JSON; mengembalikan array kosong bila tidak valid. */
    private function readPayload(): array
    {
        try {
            $data = $this->request->getJSON(true);
        } catch (\Throwable $e) {
            return [];
        }

        return is_array($data) ? $data : [];
    }

    /** Mengembalikan respons error (422) bila data tidak valid, atau null bila valid. */
    private function validatePayload(array $data, $db, $userId)
    {
        $validation = \Config\Services::validation();
        $validation->setRules([
            'category_id'      => 'required|is_natural_no_zero',
            'type'             => 'required|in_list[income,expense]',
            'total_amount'     => 'required|numeric|greater_than[0]|less_than[10000000000000]',
            'transaction_date' => 'required|valid_date[Y-m-d]',
            'merchant_name'    => 'permit_empty|max_length[150]',
            'notes'            => 'permit_empty|max_length[2000]',
        ]);
        if (!$validation->run($data)) {
            return $this->failValidationErrors($validation->getErrors());
        }

        // Kategori harus ada dan boleh dipakai pengguna ini (bawaan atau miliknya)
        $category = $db->table('categories')
            ->where('id', $data['category_id'])
            ->groupStart()->where('user_id IS NULL')->orWhere('user_id', $userId)->groupEnd()
            ->get()->getRowArray();
        if (!$category) {
            return $this->failValidationErrors(['category_id' => 'Kategori tidak ditemukan']);
        }

        if (isset($data['items'])) {
            if (!is_array($data['items'])) {
                return $this->failValidationErrors(['items' => 'items harus berupa daftar']);
            }
            foreach ($data['items'] as $i => $item) {
                $name  = is_array($item) ? trim((string) ($item['item_name'] ?? '')) : '';
                $price = is_array($item) ? ($item['price'] ?? null) : null;
                $qty   = is_array($item) ? ($item['quantity'] ?? 1) : 1;
                if ($name === '' || strlen($name) > 150 || !is_numeric($price) || $price < 0
                    || !is_numeric($qty) || (int) $qty < 1) {
                    return $this->failValidationErrors(['items' => 'Rincian item nomor ' . ($i + 1) . ' tidak valid']);
                }
            }
        }

        return null;
    }

    private function saveItems($db, $transactionId, array $items): void
    {
        foreach ($items as $item) {
            $db->table('transaction_items')->insert([
                'transaction_id' => $transactionId,
                'item_name'      => trim($item['item_name']),
                'quantity'       => (int) ($item['quantity'] ?? 1),
                'price'          => $item['price'],
            ]);
        }
    }
}