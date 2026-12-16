<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class AuthController extends ResourceController
{
    protected $format = 'json';

    private function formatUser(array $user): array
    {
        unset($user['password'], $user['api_token']);
        $user['avatar_url'] = !empty($user['avatar'])
            ? base_url('uploads/avatars/' . $user['avatar'])
            : null;
        return $user;
    }

    public function register()
    {
        $data = $this->request->getJSON(true);
        $db = \Config\Database::connect();

        if (empty($data['name']) || empty($data['email']) || empty($data['password'])) {
            return $this->failValidationErrors('Semua field wajib diisi');
        }

        $exists = $db->table('users')->where('email', $data['email'])->get()->getRowArray();
        if ($exists) {
            return $this->fail('Email sudah terdaftar', 422);
        }

        $token = bin2hex(random_bytes(32));
        $insertData = [
            'name'       => $data['name'],
            'email'      => $data['email'],
            'password'   => password_hash($data['password'], PASSWORD_BCRYPT),
            'api_token'  => $token,
            'created_at' => date('Y-m-d H:i:s'),
        ];

        $db->table('users')->insert($insertData);
        $userId = $db->insertID();
        $user = $db->table('users')->where('id', $userId)->get()->getRowArray();

        return $this->respondCreated([
            'status'  => true,
            'message' => 'Registrasi berhasil',
            'data'    => [
                'user'  => $this->formatUser($user),
                'token' => $token,
            ],
        ]);
    }

    public function login()
    {
        $data = $this->request->getJSON(true);
        $db = \Config\Database::connect();

        $user = $db->table('users')->where('email', $data['email'] ?? '')->get()->getRowArray();
        if (!$user || !password_verify($data['password'] ?? '', $user['password'])) {
            return $this->fail('Email atau password salah', 401);
        }

        $token = bin2hex(random_bytes(32));
        $db->table('users')->where('id', $user['id'])->update(['api_token' => $token]);

        return $this->respond([
            'status'  => true,
            'message' => 'Login berhasil',
            'data'    => [
                'user'  => $this->formatUser($user),
                'token' => $token,
            ],
        ]);
    }

    public function user()
    {
        $user = $this->request->authUser;

        return $this->respond([
            'status' => true,
            'data'   => $this->formatUser($user),
        ]);
    }

    public function updateProfile()
    {
        $authUser = $this->request->authUser ?? null;
        if (!$authUser) {
            return $this->failUnauthorized('Token tidak valid');
        }

        $userId = $authUser['id'];
        $db     = \Config\Database::connect();
        $user   = $db->table('users')->where('id', $userId)->get()->getRowArray();

        if (!$user) {
            return $this->failNotFound('Pengguna tidak ditemukan');
        }

        $name  = $this->request->getPost('name');
        $email = $this->request->getPost('email');

        $rules = [
            'name'  => 'required|min_length[2]|max_length[100]',
            'email' => "required|valid_email|is_unique[users.email,id,{$userId}]",
        ];

        if (!$this->validate($rules)) {
            return $this->respond([
                'status'  => false,
                'message' => implode(', ', $this->validator->getErrors()),
            ], 422);
        }

        $updateData = [
            'name'  => $name,
            'email' => $email,
        ];

        $file = $this->request->getFile('avatar');
        if ($file && $file->isValid() && !$file->hasMoved()) {
            $uploadPath = FCPATH . 'uploads/avatars/';
            if (!is_dir($uploadPath)) {
                mkdir($uploadPath, 0755, true);
            }

            if (!empty($user['avatar']) && file_exists($uploadPath . $user['avatar'])) {
                @unlink($uploadPath . $user['avatar']);
            }

            $newName = $file->getRandomName();
            $file->move($uploadPath, $newName);
            $updateData['avatar'] = $newName;
        }

        $db->table('users')->where('id', $userId)->update($updateData);
        $updatedUser = $db->table('users')->where('id', $userId)->get()->getRowArray();

        return $this->respond([
            'status'  => true,
            'message' => 'Profil berhasil diperbarui',
            'user'    => $this->formatUser($updatedUser),
        ]);
    }

    public function logout()
    {
        $user = $this->request->authUser;
        $db = \Config\Database::connect();
        $db->table('users')->where('id', $user['id'])->update(['api_token' => null]);

        return $this->respond([
            'status'  => true,
            'message' => 'Logout berhasil',
        ]);
    }
}