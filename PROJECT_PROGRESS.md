# PROJECT_PROGRESS.md — MyBudget

Kemas kini terakhir: 25 November 2026 (selepas Fasa 1)

## Ringkasan status

| Fasa | Perkara | Status |
|---|---|---|
| 0 | Audit projek sedia ada | ✅ Selesai (25/11/2026) |
| 0.5 | Persediaan: Git, warna, struktur folder, dokumen | ✅ Selesai |
| 1 | Skema DB + RLS, Supabase Auth, pendaftaran pelajar, profil | ✅ Kod siap — **menunggu ujian pada peranti** |
| 2 | Dashboard pelajar (data sebenar) | ⏳ Belum mula |
| 3 | Transaksi CRUD, kategori pelajar, bajet bulanan, perancang semester, amaran | ⏳ |
| 4 | Allowance Tracker, Survival Mode, Insights, Shared Expense | ⏳ |
| 5 | Simpanan, laporan & carta, literasi kewangan, kuiz | ⏳ |
| 6 | Integrasi penuh, buang data palsu, ujian pengasingan data | ⏳ |
| 7 | Ujian, UAT, SUS, dokumentasi | ⏳ |

## Hasil audit Fasa 0 (ringkas)
- Projek asal ialah prototaip UI (`lib/` + `pubspec.yaml` sahaja, ~1,900 baris), tiada folder `android/`.
- Tiada Supabase, tiada pengesahan sebenar (butang Log in / Sign up terus masuk aplikasi).
- Semua data ditulis terus dalam kod (nama, baki, transaksi, carta).
- Butang Save transaction, penapis, carian, menu Profile tidak berfungsi.
- Kategori generik (7), tiada kategori pendapatan.

## Fasa 1 — siap
- [x] Git checkpoint sebelum perubahan
- [x] Palet warna jenama (#073F30, #126C51, #B8F02B, #F5F8F3, #657F75)
- [x] Ganti `withOpacity` (deprecated) dengan pemalar ARGB
- [x] Skema penuh 11 jadual + RLS + trigger (`supabase/migrations/0001_initial_schema.sql`)
- [x] Ujian RLS tempatan pada PostgreSQL 16 (lulus — lihat `supabase/tests/`)
- [x] Supabase Auth: daftar, log masuk, log keluar, sesi automatik (AuthGate), reset kata laluan (kod OTP)
- [x] Welcome Screen dengan identiti pelajar
- [x] Pendaftaran pelajar: nama, email, universiti (cadangan + taip bebas), program, tahun, semester, sumber kewangan
- [x] Validasi borang
- [x] Skrin Profile guna data sebenar + Edit Profile
- [x] Home menunjukkan nama pelajar sebenar
- [x] Ujian unit (validators, model profil) dan ujian widget
- [x] `flutter test`: 13/13 lulus (dijalankan oleh pembangun, 25/11/2026)
- [x] `flutter analyze`: 24 isu jenis *info* (tiada error/warning) — semua dibetulkan; perlu dijalankan semula untuk sahkan 0 isu
- [ ] **Belum disahkan:** larian pada Android dengan Supabase sebenar

## Masih data palsu (akan diganti)
- Home: baki, pendapatan, perbelanjaan, % bajet, transaksi terkini → Fasa 2/3
- Transactions, Budget, Reports: semua data → Fasa 3/5
- Add transaction: tidak menyimpan → Fasa 3

## Keputusan teknikal penting
| Keputusan | Sebab |
|---|---|
| Provider untuk state management | Ringan, mudah difahami untuk FYP |
| Kunci Supabase melalui `--dart-define-from-file=env.json` | Tiada kunci dalam kod / GitHub, tiada pakej tambahan |
| Profil dicipta oleh trigger DB (`handle_new_user`) | Berfungsi walaupun pengesahan email dihidupkan (tiada sesi semasa daftar) |
| Reset kata laluan guna kod OTP, bukan pautan | Tiada konfigurasi deep link Android |
| Wang `numeric(12,2)` dalam DB | Tepat, tiada ralat pembundaran float |
| Kandungan literasi kewangan disimpan dalam aplikasi; hanya keputusan kuiz dalam DB | Kurang kerumitan; kandungan statik |
| Kategori sistem (`user_id NULL`) + kategori pengguna | Kategori pelajar standard, boleh ditambah sendiri |
| `notifications.dedupe_key` unik | Elak notifikasi berganda |
| `transactions.shared_expense_id` unik | Elak rekod perbelanjaan berganda dari kalkulator kongsi |
| `allowance_periods.income_transaction_id` | Elak elaun dikira dua kali (rekod elaun + transaksi pendapatan) |
| Satu semester aktif sahaja bagi setiap pelajar (indeks unik separa) | Pengiraan semester yang jelas |
| Hanya lajur akademik boleh dikemas kini dalam `profiles` (column grant) | Email/id tidak boleh diubah dari aplikasi |

## Peraturan perniagaan (dirancang, untuk Fasa 3–4)
- Dana semester = elaun semester + PTPTN/biasiswa.
- Dana boleh belanja = dana semester − yuran pengajian − yuran penginapan − komitmen lain − simpanan kecemasan.
- Bajet harian disyorkan = baki boleh belanja ÷ hari berbaki (minimum 1 hari; jika baki ≤ 0 → amaran Survival Mode).
- Perbelanjaan kategori Tuition Fees / Hostel Fees yang sudah dikira sebagai komitmen tidak ditolak dua kali.

## Isu diketahui
- Perkhidmatan email lalai Supabase hanya menghantar kepada ahli pasukan projek. Untuk UAT: matikan
  "Confirm email" atau sediakan Custom SMTP. Lihat `docs/SUPABASE_SETUP.md`.
- `flutter_lints` masih ^3.0.0 (tidak dinaik taraf untuk elak perubahan tidak perlu).
