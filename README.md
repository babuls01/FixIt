# FixIt — Flutter + Supabase (Pelanggan + Admin CMS)

Aplikasi pemesanan servis elektronik lengkap (13 layar pelanggan + 4 tab Dashboard Admin) yang terhubung ke Supabase Auth, PostgreSQL Database, dan Storage.

## Cara Menjalankan Setelah Ekstrak
1. Jalankan `supabase_schema.sql` di **Supabase SQL Editor** (aman dijalankan ulang).
2. Buka folder `fixit_app` di terminal / VS Code, lalu jalankan:
   ```bash
   flutter create .
   flutter pub get
   flutter run
   ```
3. Untuk masuk sebagai Admin, daftarkan akun lalu ubah kolom `role` di tabel `public.profiles` menjadi `admin`.
