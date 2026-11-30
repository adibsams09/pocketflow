# PROJECT_PROGRESS.md — MyBudget

Kemas kini terakhir: 29 November 2026 (Fasa 4 — kod siap, menunggu ujian)

## Ringkasan status

| Fasa | Perkara | Status |
|---|---|---|
| 0 | Audit projek sedia ada | ✅ Selesai (25/11/2026) |
| 0.5 | Persediaan: Git, warna, struktur folder, dokumen | ✅ Selesai |
| 1 | Skema DB + RLS, Supabase Auth, pendaftaran pelajar, profil | ✅ Aplikasi berjalan pada emulator & bersambung ke Supabase (26/11/2026); keputusan 5 ujian manual belum direkod |
| 2 | Dashboard pelajar + Allowance Tracker, Semester Overview, Insights, Savings, Survival Mode + borang input minimum | ✅ Disahkan 27/11/2026: analyze bersih, 33 ujian lulus, 7 ujian manual lulus di telefon |
| 3 | Transaksi CRUD, bajet bulanan, amaran dalam aplikasi, rekod berulang + pengesanan corak, kategori sendiri | ✅ Disahkan 28/11/2026: migration 0002 dijalankan, analyze bersih, 48 ujian lulus, ujian manual lulus di telefon |
| 4 | Shared Expense Calculator, skrin terperinci Survival Mode & Insights, notifikasi sistem Android | 🟡 Kod siap — menunggu migration 0003, `flutter pub get/analyze/test` & ujian telefon |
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

## Fasa 2 — kod siap (26/11/2026)
Skop diluluskan: Pilihan A (dashboard + borang input minimum), tempoh elaun = tarikh terima → tarikh elaun seterusnya, ambang Survival Mode 85% / 50%.
- [x] Dashboard Home guna data Supabase sebenar (tiada data palsu)
- [x] Student Allowance Tracker (baki, belanja, % guna, had harian, elaun lewat)
- [x] Semester Financial Overview (hari berbaki, % berlalu, had harian/mingguan)
- [x] Student Spending Insights (6 kumpulan kategori pelajar, donut, insight ≥3 transaksi, banding bulan lepas)
- [x] Student Savings Goals (3 sasaran aktif, progress, tambah simpanan, templat pelajar)
- [x] Student Survival Mode (Healthy/Caution/Survival/Critical, cadangan kurangkan kategori bukan keperluan)
- [x] Ringkasan bulan ini (pendapatan, perbelanjaan, beza) + 5 transaksi terkini
- [x] Borang: Tambah transaksi (simpan ke DB), Tetapan elaun (+ rekod sebagai pendapatan), Pelan semester (pratonton langsung), Sasaran simpanan, Tambah simpanan
- [x] Empty state, loading, ralat + Try again, tarik-untuk-refresh
- [x] Ujian unit formula (`test/finance_calculator_test.dart`, `test/money_test.dart`)
- [x] Disahkan: `flutter analyze` bersih, `flutter test` 33/33, 7 ujian manual lulus pada telefon (27/11/2026)
- [x] Pembetulan selepas ujian: pendapatan lain (part-time, keluarga) dalam tempoh elaun kini menambah baki elaun

## Fasa 3 — kod siap (27/11/2026)
Diluluskan: notifikasi dalam aplikasi sahaja (1A), berulang bulanan + mingguan, pengesanan corak, migration 0002.
- [x] Migration `0002_recurring_transactions.sql` + ujian SQL tempatan (`supabase/tests/phase3_test.sql`, output disimpan)
- [x] **Pembetulan keselamatan** ditemui semasa ujian: pautan `recurring_id`, `shared_expense_id`, `income_transaction_id`
      kini disahkan milik pelajar yang sama (trigger), kerana foreign key tidak menyemak pemilikan
- [x] Tab Transactions: data sebenar, pemilih bulan, jumlah bulan, penapis jenis/kategori, carian, dikumpul ikut tarikh, ketik untuk edit
- [x] Edit & padam transaksi (dialog pengesahan); amaran jika dipautkan ke elaun atau dijana oleh rekod berulang
- [x] Tab Budget: had bulanan keseluruhan + bajet kategori, bar kemajuan (hijau/kuning/merah), baki/terlebih, salin dari bulan lepas, perbelanjaan tanpa bajet
- [x] Amaran dalam aplikasi (loceng + bilangan belum baca, skrin Notifications, tanda dibaca): bajet 80% / 100% / terlebih, elaun rendah (Survival/Critical), sasaran simpanan & semester tamat ≤ 7 hari; tiada pendua (`dedupe_key`)
- [x] Rekod berulang (mingguan/bulanan): pilihan "Repeat" dalam borang transaksi, senarai, edit, jeda/sambung, padam; direkod automatik semasa aplikasi dibuka (maks 12 sekali gus, tiada pendua)
- [x] Pengesanan corak berasaskan peraturan: kategori sama, jumlah ±10%, hari ±3 dalam 2 bulan lepas → cadangan
- [x] Kategori sendiri dari borang transaksi
- [x] Menu Profile: Monthly budget, Recurring transactions, Notifications kini berfungsi
- [x] Ujian unit baharu: `test/phase3_logic_test.dart` (14 ujian)
- [x] Disahkan oleh pembangun (28/11/2026): migration 0002 di Supabase, `flutter analyze`, `flutter test` 48/48, ujian manual di telefon
- [x] Pembetulan selepas ujian: skrin gelap selepas padam bajet → pengesahan & padam dipindahkan dari bottom sheet ke skrin Budget
- [x] Pembetulan analyze: import hilang dalam ujian, `!` tidak perlu

## Fasa 4 — kod siap (29/11/2026)
Diluluskan: notifikasi sistem Android (Pilihan A, tempatan), peringatan harian 9:00 malam, digabung dalam Fasa 4, migration 0003, skrin terperinci.
- [x] Migration `0003_notifications_and_utilities.sql` + ujian SQL tempatan (`supabase/tests/phase4_test.sql`, output disimpan)
- [x] Shared Expense Calculator: 8 jenis, jumlah ÷ peserta (2–50) secara langsung, pembundaran sen yang tepat, simpan bahagian sendiri sebagai expense sekali sahaja, sejarah + padam
- [x] Survival Mode detail: status, unjuran (purata harian, tarikh wang habis, kekurangan), keperluan vs kehendak, cadangan potong kategori bukan keperluan, penafian
- [x] Spending Insights detail: belanja & purata harian bulan ini, kategori tertinggi, banding bulan lepas (hari yang sama), keperluan vs kehendak, prestasi bajet, trend semester bulanan, kumpulan kategori
- [x] Notifikasi sistem Android: amaran baharu dipaparkan di bar status; peringatan harian (lalai 9:00 PM); 8:00 AM sehari sebelum rekod berulang; 9:00 AM sehari sebelum sasaran simpanan; 7 hari sebelum semester tamat
- [x] Skrin Notification settings (hidup/mati, peringatan harian, masa, ujian notifikasi); permintaan kebenaran kali pertama dengan penerangan
- [x] Pakej: `flutter_local_notifications` (>=20 <23), `timezone`; Android: desugaring, receiver, `RECEIVE_BOOT_COMPLETED`, `INTERNET`; label aplikasi "MyBudget"
- [x] Ujian unit baharu: `test/phase4_logic_test.dart`
- [ ] Belum disahkan: migration 0003, `flutter pub get/analyze/test`, ujian telefon

## Masih data palsu (akan diganti)
- Reports: semua data → Fasa 5
- Edit/padam sasaran simpanan, senarai penuh → Fasa 5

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

## Peraturan perniagaan (dilaksanakan dalam `lib/utils/finance_calculator.dart`)
- Wang dikira dalam **sen (int)**; pembahagian dibundarkan ke bawah (tidak pernah terlebih cadang).
- **Elaun:** boleh belanja = elaun − komitmen − simpanan dirizab; pendapatan lain = income dalam tempoh elaun
  (kecuali transaksi yang dipautkan kepada elaun); belanja = expense dari tarikh terima hingga hari ini;
  baki = boleh belanja + pendapatan lain − belanja; % guna = belanja ÷ (boleh belanja + pendapatan lain);
  had harian dirancang (asas Survival Mode) kekal berdasarkan elaun sahaja; had harian = baki ÷ hari ke elaun seterusnya; jika tarikh elaun seterusnya sudah lepas → 0 hari, minta rekod elaun baharu.
- **Elaun vs pendapatan:** rekod elaun boleh dipautkan ke satu transaksi pendapatan (`income_transaction_id`) — tracker guna rekod elaun, laporan guna transaksi; tiada kiraan berganda.
- **Survival Mode:** guna elaun aktif jika ada, jika tidak guna pelan semester yang sedang berjalan.
  Nisbah = had harian semasa ÷ had harian dirancang. Critical: baki ≤ 0; Survival: < 50%; Caution: < 85%; Healthy: selainnya.
- **Insights:** hanya jika ≥ 3 expense bulan ini; perbandingan bulan lepas hanya jika bulan lepas juga ≥ 3 expense.
- **Kumpulan kategori:** Food, Transport, Academic, College & Living, Entertainment, Others (`lib/constants/spending_groups.dart`).

## Peraturan perniagaan Fasa 3
- **Tahap bajet:** ok < 80%; near 80–99%; reached = 100% tepat; exceeded > 100%. Bajet keseluruhan kira semua perbelanjaan bulan itu; bajet kategori kira kategori itu sahaja.
- **Amaran:** satu kunci unik bagi setiap amaran (cth. `budget_80:2026-11:overall`); hanya tahap tertinggi bagi setiap bajet; DB abaikan kunci sedia ada.
- **Berulang bulanan:** kekalkan hari bulan tarikh mula (31 → hari terakhir bulan pendek, kemudian kembali ke 31). Mingguan: +7 hari.
- **Sambung semula selepas jeda:** tarikh yang terlepas semasa jeda dilangkau (tidak direkod).
- **Corak:** hanya perbelanjaan manual (bukan dijana); diabaikan jika sudah ada rekod berulang aktif bagi kategori & jumlah serupa; cadangan bermula bulan depan pada hari yang sama.

## Peraturan perniagaan Fasa 4
- **Kongsi belanja:** bahagian asas = jumlah sen ÷ peserta (dibundar ke bawah); baki sen dibayar 1 sen lebih oleh beberapa orang supaya jumlah tepat. Bahagian sendiri = bahagian asas. Minimum 1 sen seorang.
- **Unjuran:** purata harian = belanja ÷ hari berlalu (termasuk hari ini); unjuran = purata × hari berbaki; wang habis jika unjuran > baki; tarikh habis = hari ini + (baki ÷ purata) hari.
- **Cadangan potong:** tampung kekurangan daripada kategori bukan keperluan, terbesar dahulu, tidak melebihi jumlah yang telah dibelanjakan.
- **Notifikasi:** zon masa Asia/Kuala_Lumpur; jadual "inexact" (boleh lewat beberapa minit); jadual disusun semula pada setiap refresh (cancelAll + jadual semula, maks 40); amaran baharu sahaja dipaparkan (dikembalikan oleh upsert).
- **Kebenaran:** jika pelajar pilih "Not now" atau Android menolak, tetapan dimatikan supaya tidak ditanya berulang kali.

## Peraturan perniagaan semester
- Dana semester = elaun semester + PTPTN/biasiswa.
- Dana boleh belanja = dana semester − yuran pengajian − yuran penginapan − komitmen lain − simpanan kecemasan.
- Bajet harian disyorkan = baki boleh belanja ÷ hari berbaki (minimum 1 hari; jika baki ≤ 0 → amaran Survival Mode).
- Perbelanjaan kategori Tuition Fees / Hostel Fees yang sudah dikira sebagai komitmen tidak ditolak dua kali.

## Isu diketahui
- **iPhone:** tidak dibina/diuji (perlu Mac + Xcode). Notifikasi sistem untuk Android sahaja.
- **Push dari server (FCM):** tidak dilaksanakan; amaran bajet dikira apabila aplikasi dibuka. Cadangan future work.
- **Forgot password:** templat email Supabase dikunci pada pelan percuma (sejak Jun 2026), jadi kod 6 digit tidak dihantar. Perlu pilih sebelum UAT: (A) Custom SMTP, atau (B) tukar kepada reset melalui pautan + deep link.
- Perkhidmatan email lalai Supabase hanya menghantar kepada ahli pasukan projek. Untuk UAT: matikan
  "Confirm email" atau sediakan Custom SMTP. Lihat `docs/SUPABASE_SETUP.md`.
- `flutter_lints` masih ^3.0.0 (tidak dinaik taraf untuk elak perubahan tidak perlu).
