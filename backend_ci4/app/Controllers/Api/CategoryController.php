<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class CategoryController extends ResourceController
{
    protected $format = 'json';

    public function index()
    {
        $userId = $this->request->authUser['id'];
        $db     = \Config\Database::connect();

        $categories = $db->table('categories')
            ->groupStart()
                ->where('user_id IS NULL')
                ->orWhere('user_id', $userId)
            ->groupEnd()
            ->orderBy('id', 'ASC')
            ->get()->getResultArray();

        foreach ($categories as &$cat) {
            $cat['id']      = (int) $cat['id'];
            $cat['user_id'] = $cat['user_id'] !== null ? (int) $cat['user_id'] : null;
        }

        return $this->respond(['status' => true, 'data' => $categories]);
    }

    public function create()
    {
        $userId = $this->request->authUser['id'];
        $data   = $this->request->getJSON(true);
        $db     = \Config\Database::connect();

        $db->table('categories')->insert([
            'user_id'    => $userId,
            'name'       => $data['name'],
            'type'       => $data['type'],
            'icon'       => $data['icon'] ?? 'category',
            'created_at' => date('Y-m-d H:i:s'),
        ]);

        return $this->respondCreated(['status' => true, 'message' => 'Kategori berhasil ditambahkan']);
    }

    public function delete($id = null)
    {
        $userId = $this->request->authUser['id'];
        $db     = \Config\Database::connect();

        $db->table('categories')->where(['id' => $id, 'user_id' => $userId])->delete();
        return $this->respond(['status' => true, 'message' => 'Kategori dihapus']);
    }
}