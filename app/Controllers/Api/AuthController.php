<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class AuthController extends ResourceController
{
    protected $format = 'json';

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
        $user = $db->table('users')->select('id, name, email')->where('id', $userId)->get()->getRowArray();

        return $this->respondCreated([
            'status'  => true,
            'message' => 'Registrasi berhasil',
            'data'    => [
                'user'  => $user,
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

        unset($user['password'], $user['api_token']);

        return $this->respond([
            'status'  => true,
            'message' => 'Login berhasil',
            'data'    => [
                'user'  => $user,
                'token' => $token,
            ],
        ]);
    }

    public function user()
    {
        $user = $this->request->authUser;
        unset($user['password'], $user['api_token']);

        return $this->respond([
            'status' => true,
            'data'   => $user,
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