<?php

namespace App\Database\Seeds;

use CodeIgniter\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run()
    {
        $data = [
            // Kategori Pengeluaran (cocok dengan _detectCategory di ocr_service.dart)
            ['user_id' => null, 'name' => 'Makanan & Minuman', 'type' => 'expense', 'icon' => 'restaurant'],
            ['user_id' => null, 'name' => 'Belanja Harian', 'type' => 'expense', 'icon' => 'shopping_cart'],
            ['user_id' => null, 'name' => 'Transportasi', 'type' => 'expense', 'icon' => 'directions_car'],
            ['user_id' => null, 'name' => 'Tagihan & Utilitas', 'type' => 'expense', 'icon' => 'receipt'],
            ['user_id' => null, 'name' => 'Kesehatan', 'type' => 'expense', 'icon' => 'medical_services'],
            ['user_id' => null, 'name' => 'Hiburan', 'type' => 'expense', 'icon' => 'movie'],
            ['user_id' => null, 'name' => 'Lainnya', 'type' => 'expense', 'icon' => 'category'],
            // Kategori Pemasukan
            ['user_id' => null, 'name' => 'Gaji', 'type' => 'income', 'icon' => 'payments'],
            ['user_id' => null, 'name' => 'Bonus / Hadiah', 'type' => 'income', 'icon' => 'card_giftcard'],
            ['user_id' => null, 'name' => 'Pemasukan Lainnya', 'type' => 'income', 'icon' => 'account_balance_wallet'],
        ];

        $this->db->table('categories')->insertBatch($data);
    }
}