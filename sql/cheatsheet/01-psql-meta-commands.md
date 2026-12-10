# Cheat Sheet 1: psql Meta-commands

Perintah berawalan backslash dijalankan oleh psql (client), bukan dikirim ke server.

```text
psql -h localhost -p 5432 -U app_journal -d journal_db   # konek

\conninfo        info koneksi aktif           \l          daftar database
\c journal_db    pindah database              \dn         daftar schema
\dt              daftar tabel                 \dt+        tabel + ukuran
\d account       struktur tabel/index/FK      \di         daftar index
\dv  \df         daftar view / function       \du         daftar role
\x auto          tampilan vertikal otomatis   \timing on  tampilkan durasi query
\i file.sql      jalankan file SQL            \o out.txt  simpan output ke file
\e               edit query di editor         \watch 5    ulangi query tiap 5 detik
\copy account TO 'account.csv' CSV HEADER     ekspor ke CSV (sisi client)
\?  bantuan meta-command     \h CREATE INDEX  bantuan sintaks SQL     \q  keluar
```
