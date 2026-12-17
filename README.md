# Smart Expense Tracker

Aplikasi Manajemen Keuangan Pribadi dengan Kategori Pengeluaran.
Tugas Besar Pemrograman Mobile, Kelompok 10.

Aplikasi mencatat pemasukan dan pengeluaran, mengelompokkannya per kategori, memantau anggaran bulanan, dan membaca struk belanja dengan **Google ML Kit** (Text Recognition). Hasil pembacaan struk diolah menjadi nama toko, total, tanggal, rincian barang, dan saran kategori, lalu dikonfirmasi pengguna sebelum dikirim ke **REST API** dan disimpan di database.

## Anggota

| Anggota | Peran | Bagian yang dikerjakan |
|---|---|---|
| Misliani | Front-End (Flutter) | Aplikasi mobile, state Provider, integrasi REST API (Dio), CRUD transaksi, kategori, dan anggaran di sisi klien |
| Patricia Dameuli Sinaga | Back-End dan Basis Data | Migration dan seeder MySQL, REST API CodeIgniter 4, autentikasi token Bearer, seluruh endpoint |
| Nafilatul Laili | OCR (ML Kit), UI/UX, Build, Dokumentasi | Pembacaan dan pengolahan struk (`OcrService`), desain antarmuka, build APK, pengujian, laporan |

Dosen pengampu: Rafi'e, S.Kom M.Kom

## Fitur

- Registrasi, login, dan logout (token Bearer)
- Dashboard: saldo, pemasukan, pengeluaran, grafik per kategori, transaksi terbaru
- CRUD transaksi (pemasukan dan pengeluaran), termasuk rincian barang
- Kategori bawaan dan kategori buatan sendiri
- Anggaran per kategori per bulan, dengan sisa anggaran dan persentase pemakaian
- Scan struk dari kamera atau galeri (Google ML Kit), lalu koreksi hasil di layar konfirmasi
- Profil pengguna

## Teknologi

| Bagian | Teknologi |
| --- | --- |
| Aplikasi | Flutter (Android), Provider, Dio, fl_chart |
| Machine learning | Google ML Kit Text Recognition (`google_mlkit_text_recognition`) |
| Backend | CodeIgniter 4 (PHP) |
| Database | MySQL |

## Struktur Repository

```
mobile_expense_tracker/   Aplikasi Flutter
backend_ci4/              REST API CodeIgniter 4
```

## Alur Sistem

```
Pengguna -> Aplikasi Flutter -> Google ML Kit -> Pengolahan hasil -> REST API (CodeIgniter 4) -> MySQL
```

## Menjalankan Backend

Kebutuhan: PHP 8.2 atau lebih baru, Composer, dan MySQL (misalnya XAMPP).

1. Buat database kosong bernama `db_smart_expense` di phpMyAdmin.
2. Di folder `backend_ci4`:
   ```
   composer install
   copy env .env
   ```
3. Atur database di file `.env`:
   ```
   database.default.hostname = 127.0.0.1
   database.default.database = db_smart_expense
   database.default.username = root
   database.default.password =
   database.default.DBDriver = MySQLi
   ```
4. Buat tabel dan isi kategori bawaan:
   ```
   php spark migrate
   php spark db:seed CategorySeeder
   ```
5. Jalankan server (port 8080):
   ```
   php spark serve --host 0.0.0.0
   ```

## Menjalankan Aplikasi

Kebutuhan: Flutter SDK dan HP Android (USB debugging aktif) atau emulator.

1. Atur alamat API di `mobile_expense_tracker/lib/config/api_config.dart`:
   - HP dan laptop di WiFi yang sama: `http://IP-LAPTOP:8080/api`
   - HP tersambung kabel: jalankan `adb reverse tcp:8080 tcp:8080`, lalu pakai `http://localhost:8080/api`
2. Di folder `mobile_expense_tracker`:
   ```
   flutter pub get
   flutter run
   ```

## Dokumentasi Endpoint

Alamat dasar: `http://localhost:8080/api`. Semua endpoint selain register dan login memerlukan header `Authorization: Bearer <token>`. Data dikirim dan diterima dalam format JSON.

| Method | Endpoint | Fungsi |
| --- | --- | --- |
| POST | `/register` | Daftar akun baru |
| POST | `/login` | Login, mengembalikan token |
| GET | `/user` | Data pengguna yang login |
| POST | `/logout` | Logout |
| POST | `/profile/update` | Ubah profil dan foto (multipart) |
| GET | `/dashboard?month=&year=` | Ringkasan saldo, pemasukan, pengeluaran, per kategori |
| GET | `/categories` | Daftar kategori |
| POST | `/categories` | Tambah kategori |
| DELETE | `/categories/{id}` | Hapus kategori |
| GET | `/transactions` | Daftar transaksi (filter: `type`, `category_id`, `month`, `year`, `start_date`, `end_date`) |
| POST | `/transactions` | Tambah transaksi |
| PUT | `/transactions/{id}` | Ubah transaksi |
| DELETE | `/transactions/{id}` | Hapus transaksi |
| GET | `/budgets?month=&year=` | Daftar anggaran beserta pemakaiannya |
| POST | `/budgets` | Tambah atau ubah anggaran kategori |
| DELETE | `/budgets/{id}` | Hapus anggaran |

Contoh login:

```
POST /api/login
{"email": "user@contoh.com", "password": "rahasia123"}
```
```
{"status": true, "message": "Login berhasil", "data": {"user": {...}, "token": "..."}}
```

Contoh tambah transaksi:

```
POST /api/transactions
{
  "category_id": 1,
  "type": "expense",
  "merchant_name": "Aroema",
  "total_amount": 33000,
  "transaction_date": "2025-10-14",
  "notes": "",
  "is_from_ocr": true,
  "items": [{"item_name": "Nasi Goreng", "quantity": 1, "price": 20000}]
}
```

Pada endpoint transaksi, kesalahan input dibalas dengan kode 422 berisi pesan per kolom, ID yang bukan milik pengguna atau tidak ditemukan dengan 404, dan token yang salah dengan 401 di semua endpoint terlindungi.

## Struktur Database

| Tabel | Kolom utama |
| --- | --- |
| `users` | id, name, email, password (hash), api_token, avatar |
| `categories` | id, user_id (kosong untuk kategori bawaan), name, type (income/expense), icon |
| `transactions` | id, user_id, category_id, type, merchant_name, total_amount, transaction_date, notes, is_from_ocr |
| `transaction_items` | id, transaction_id, item_name, quantity, price |
| `budgets` | id, user_id, category_id, amount, month, year |

Tabel dibuat oleh migration di `backend_ci4/app/Database/Migrations`.

## Cara Kerja Scan Struk

1. Pengguna memotret struk atau memilih foto dari galeri.
2. ML Kit Text Recognition membaca teks struk langsung di perangkat.
3. Kelas `OcrService` mengolah teks itu: nama toko dari baris teratas, tanggal (dd/mm/yyyy atau yyyy-mm-dd), total dari baris yang memuat kata "total", rincian barang dari baris yang memuat harga, dan saran kategori dari kata kunci.
4. Hasil ditampilkan di layar konfirmasi agar dapat dikoreksi, kemudian dikirim ke REST API.

## Pengujian

Hasil pengujian fungsi dan pembacaan struk ada di laporan proyek.