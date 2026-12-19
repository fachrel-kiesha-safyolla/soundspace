# SoundSpace

SoundSpace membantu pelanggan menemukan tempat usaha di Balikpapan dan membantu pengusaha mengelola profil usahanya.

Pengusaha dapat mendaftarkan berbagai jenis usaha dengan memilih kategori dari daftar, seperti studio musik, toko alat musik, kuliner, salon, bengkel, atau layanan lainnya. Pelanggan dapat menelusuri semua usaha, mencari berdasarkan nama, kategori, alamat, atau deskripsi, lalu menyaring daftar berdasarkan kategori. Data kategori lama `studio` dan `toko` tetap ditampilkan sebagai Studio Musik dan Toko Alat Musik.

Saat mendaftarkan atau mengubah usaha, kategori dipilih dari daftar yang tersedia dan alamat dipetakan menjadi koordinat. Pelanggan dapat memberi izin lokasi HP untuk mengurutkan usaha dari yang terdekat; fitur ini tidak memerlukan Google Maps API.

Saat pertama kali masuk, akun pengusaha berkode `sound1` mendapat enam daftar usaha contoh yang bisa diedit.

Pengusaha dapat memilih foto usaha dari galeri. Foto dikompres dan disimpan sebagai data gambar pada dokumen Firestore (maksimal 600 KB sebelum encoding), sehingga tidak memerlukan Firebase Storage atau paket Blaze khusus untuk foto. Penggunaan tetap mengikuti kuota gratis Firestore dan batas ukuran dokumen Firestore.

## Menjalankan aplikasi

Pastikan Flutter tersedia dan konfigurasi Firebase untuk aplikasi telah disiapkan, lalu jalankan:

```shell
flutter pub get
flutter run
```
