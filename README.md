# Aplikasi Flutter Web — Baterai Copotan Laptop

## Fitur
- Dashboard ringkasan baterai.
- CRUD data baterai (tambah, lihat, ubah, hapus).
- Pencarian berdasarkan kode, merek, atau model.
- Form pencatatan hasil pemeriksaan.
- Riwayat pemeriksaan.
- Rekap laporan sederhana.
- Penyimpanan lokal browser dengan `shared_preferences`.

## Menjalankan
Pastikan Flutter SDK terpasang. Di folder proyek jalankan:

```bash
flutter pub get
flutter run -d chrome
```

Build untuk web:

```bash
flutter build web
```

Hasil build berada di `build/web`.

## Catatan
- Tiga data awal adalah data dummy/contoh.
- Data disimpan di browser/perangkat lokal, belum tersinkron ke perangkat lain.
- Untuk penggunaan multi-pengguna, tambahkan backend/database server seperti Firebase, Supabase, atau REST API + MySQL.
- Aplikasi tidak mengukur kesehatan baterai secara otomatis. Hasil pemeriksaan dimasukkan petugas/teknisi setelah tes fisik atau pengukuran.
