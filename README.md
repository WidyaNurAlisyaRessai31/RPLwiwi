# Manik Aksesoris - Flutter

Aplikasi marketplace satu toko berbasis Flutter dengan SQLite lokal untuk MVP Android/iOS.

## Menjalankan
1. Pastikan Flutter SDK sudah terpasang, lalu jalankan `flutter pub get`.
2. Android/iOS: `flutter run` pada emulator/perangkat.
3. Windows/Linux/macOS: `flutter run -d windows` (memakai `sqflite_common_ffi`).
4. Web (Chrome): jalankan SEKALI perintah berikut agar `sqlite3.wasm` dan worker tersalin ke folder `web/`:
   `dart run sqflite_common_ffi_web:setup`
   lalu `flutter run -d chrome`. Tanpa langkah ini muncul error `databaseFactory not initialized`.

## Akun demo
- Admin: username `admin`, password `admin123`.
- Pembeli: buat akun melalui menu **Belum punya akun? Daftar sekarang**.

## Fitur inti yang tersedia\n- Registrasi dan login menggunakan username atau email; validasi username dan password ditampilkan terpisah.\n- Sesi dipulihkan melalui secure storage dan dihapus saat logout.\n- Katalog, kategori, pencarian, detail produk, favorit, dan keranjang persisten.\n- Checkout dengan validasi penerima, kurir, metode pembayaran, dan transaksi SQLite.\n- Riwayat pesanan pembeli; admin dapat mengelola produk/kategori dan memperbarui status pesanan.\n- Profil dapat diperbarui dan password dapat diganti dengan verifikasi password lama.\n\n## Basis data
Database SQLite `manik_aksesoris.db` dibuat otomatis pada perangkat saat aplikasi pertama kali dijalankan. Tabel: `pengguna`, `kategori`, `produk`, `keranjang`, `item_keranjang`, `favorit`, `alamat_pengiriman`, `pesanan`, dan `detail_pesanan`.

Data awal delapan kategori dan delapan produk dimasukkan saat database pertama kali dibuat. Untuk mengulang seed data saat pengembangan, hapus data aplikasi dari perangkat/emulator agar database dibuat ulang.

## Catatan batasan MVP
Autentikasi lokal dan hash SHA-256 bersalt hanya untuk demonstrasi offline, bukan autentikasi produksi. Integrasi produksi tetap memerlukan backend REST API, password hashing yang sesuai di server, HTTPS, dan penyimpanan token aman. Ongkir Rp10.000 pada checkout merupakan nilai demonstrasi karena SRS belum menetapkan tarif final. Pembayaran transfer masih menunggu konfirmasi admin; COD berstatus diproses. Target utama proyek sesuai SRS adalah Android/iOS; Web dan desktop didukung lewat `sqflite_common_ffi(_web)`. Di web, data disimpan di browser (IndexedDB) sehingga hilang jika data situs dihapus.
