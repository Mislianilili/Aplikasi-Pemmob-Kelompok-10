<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

class CreateSmartExpenseTables extends Migration
{
    public function up()
    {
        // 1. Tabel users (menyimpan api_token untuk autentikasi Bearer)
        $this->forge->addField([
            'id'         => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'name'       => ['type' => 'VARCHAR', 'constraint' => 100],
            'email'      => ['type' => 'VARCHAR', 'constraint' => 150, 'unique' => true],
            'password'   => ['type' => 'VARCHAR', 'constraint' => 255],
            'api_token'  => ['type' => 'VARCHAR', 'constraint' => 100, 'null' => true],
            'created_at' => ['type' => 'DATETIME', 'null' => true],
            'updated_at' => ['type' => 'DATETIME', 'null' => true],
        ]);
        $this->forge->addKey('id', true);
        $this->forge->createTable('users');

        // 2. Tabel categories
        $this->forge->addField([
            'id'         => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'user_id'    => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'null' => true],
            'name'       => ['type' => 'VARCHAR', 'constraint' => 100],
            'type'       => ['type' => 'ENUM', 'constraint' => ['income', 'expense']],
            'icon'       => ['type' => 'VARCHAR', 'constraint' => 50, 'default' => 'category'],
            'created_at' => ['type' => 'DATETIME', 'null' => true],
            'updated_at' => ['type' => 'DATETIME', 'null' => true],
        ]);
        $this->forge->addKey('id', true);
        $this->forge->addForeignKey('user_id', 'users', 'id', 'CASCADE', 'CASCADE');
        $this->forge->createTable('categories');

        // 3. Tabel transactions
        $this->forge->addField([
            'id'               => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'user_id'          => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'category_id'      => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'type'             => ['type' => 'ENUM', 'constraint' => ['income', 'expense']],
            'merchant_name'    => ['type' => 'VARCHAR', 'constraint' => 150, 'null' => true],
            'total_amount'     => ['type' => 'DECIMAL', 'constraint' => '15,2'],
            'transaction_date' => ['type' => 'DATE'],
            'notes'            => ['type' => 'TEXT', 'null' => true],
            'is_from_ocr'      => ['type' => 'TINYINT', 'constraint' => 1, 'default' => 0],
            'created_at'       => ['type' => 'DATETIME', 'null' => true],
            'updated_at'       => ['type' => 'DATETIME', 'null' => true],
        ]);
        $this->forge->addKey('id', true);
        $this->forge->addForeignKey('user_id', 'users', 'id', 'CASCADE', 'CASCADE');
        $this->forge->addForeignKey('category_id', 'categories', 'id', 'CASCADE', 'CASCADE');
        $this->forge->createTable('transactions');

        // 4. Tabel transaction_items (rincian item hasil OCR / manual)
        $this->forge->addField([
            'id'             => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'transaction_id' => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'item_name'      => ['type' => 'VARCHAR', 'constraint' => 150],
            'quantity'       => ['type' => 'INT', 'constraint' => 11, 'default' => 1],
            'price'          => ['type' => 'DECIMAL', 'constraint' => '15,2'],
        ]);
        $this->forge->addKey('id', true);
        $this->forge->addForeignKey('transaction_id', 'transactions', 'id', 'CASCADE', 'CASCADE');
        $this->forge->createTable('transaction_items');

        // 5. Tabel budgets
        $this->forge->addField([
            'id'          => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'user_id'     => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'category_id' => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'amount'      => ['type' => 'DECIMAL', 'constraint' => '15,2'],
            'month'       => ['type' => 'INT', 'constraint' => 2],
            'year'        => ['type' => 'INT', 'constraint' => 4],
            'created_at'  => ['type' => 'DATETIME', 'null' => true],
            'updated_at'  => ['type' => 'DATETIME', 'null' => true],
        ]);
        $this->forge->addKey('id', true);
        $this->forge->addForeignKey('user_id', 'users', 'id', 'CASCADE', 'CASCADE');
        $this->forge->addForeignKey('category_id', 'categories', 'id', 'CASCADE', 'CASCADE');
        $this->forge->createTable('budgets');
    }

    public function down()
    {
        $this->forge->dropTable('budgets', true);
        $this->forge->dropTable('transaction_items', true);
        $this->forge->dropTable('transactions', true);
        $this->forge->dropTable('categories', true);
        $this->forge->dropTable('users', true);
    }
}