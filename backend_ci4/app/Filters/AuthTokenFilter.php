<?php

namespace App\Filters;

use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;
use Config\Services;

class AuthTokenFilter implements FilterInterface
{
    public function before(RequestInterface $request, $arguments = null)
    {
        $authHeader = $request->getHeaderLine('Authorization');
        if (!preg_match('/Bearer\s+(\S+)/', $authHeader, $matches)) {
            return Services::response()
                ->setStatusCode(401)
                ->setJSON(['status' => false, 'message' => 'Unauthenticated']);
        }

        $token = $matches[1];
        $db = \Config\Database::connect();
        $user = $db->table('users')->where('api_token', $token)->get()->getRowArray();

        if (!$user) {
            return Services::response()
                ->setStatusCode(401)
                ->setJSON(['status' => false, 'message' => 'Token tidak valid']);
        }

        // Simpan data user aktif agar bisa diakses semua Controller
        $request->authUser = $user;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
    }
}