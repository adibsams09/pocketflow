# Panduan Persediaan Supabase — MyBudget

Ikut langkah ini **sekali sahaja** untuk menyambungkan aplikasi kepada Supabase.
Nama menu dalam dashboard Supabase mungkin berbeza sedikit mengikut versi.

---

## 1. Cipta projek Supabase

1. Pergi ke https://supabase.com dan log masuk (boleh guna akaun GitHub).
2. Klik **New project**. Pilih nama (cth. `mybudget-fyp`), tetapkan kata laluan pangkalan data
   (simpan di tempat selamat), dan pilih region **Southeast Asia (Singapore)** supaya lebih laju dari Malaysia.
3. Tunggu sehingga projek siap (1–2 minit).

## 2. Jalankan skrip pangkalan data (migration)

1. Dalam dashboard, buka **SQL Editor** → **New query**.
2. Buka fail `supabase/migrations/0001_initial_schema.sql` dalam VS Code, salin **semua**, tampal ke SQL Editor.
3. Klik **Run**. Anda patut nampak `Success. No rows returned`.
4. Semak di **Table Editor**: patut ada 11 jadual (`profiles`, `categories`, `transactions`, …)
   dan jadual `categories` patut ada 24 baris.

> Skrip ini **hanya mencipta** jadual. Ia tidak memadam apa-apa. Ia berjalan dalam satu
> transaksi — jika ada ralat, tiada apa yang berubah. **Jalankan sekali sahaja.** Jika dijalankan
> kali kedua, ia akan gagal dengan ralat "already exists" (ini selamat, tiada data rosak).

## 3. Tetapan Authentication

### 3a. Pengesahan email (Confirm email)

Buka **Authentication → Sign In / Providers → Email**.

**Penting:** Perkhidmatan email lalai Supabase **hanya menghantar email kepada ahli pasukan projek
anda** dan had kadarnya sangat rendah. Maksudnya, jika "Confirm email" dihidupkan tanpa SMTP sendiri,
responden UAT **tidak dapat mendaftar**.

Pilihan:

| Pilihan | Bila sesuai |
|---|---|
| **Matikan "Confirm email"** (disyorkan untuk pembangunan & UAT) | Pendaftaran terus log masuk. Tiada email diperlukan. |
| Hidupkan "Confirm email" **dan** sediakan Custom SMTP (cth. Brevo/Resend percuma) | Jika penyelia mahu pengesahan email sebenar. |

Aplikasi menyokong kedua-dua cara secara automatik.

### 3b. Templat email Reset Password (wajib untuk "Forgot password")

Aplikasi menggunakan **kod 6 digit** (bukan pautan), supaya tidak perlu tetapan deep link Android.

1. Buka **Authentication → Emails → Templates → Reset Password**.
2. Tambah baris ini dalam badan email (boleh kekalkan yang lain):

   ```html
   <p>Your MyBudget password reset code is: <strong>{{ .Token }}</strong></p>
   ```
3. Simpan.

> Reset kata laluan juga memerlukan email. Tanpa Custom SMTP, ia hanya berfungsi untuk email ahli
> pasukan projek Supabase anda (cukup untuk anda menguji sendiri).

## 4. Sambungkan aplikasi Flutter

1. Dalam dashboard, buka **Project Settings → API** (atau **API Keys**).
2. Salin:
   - **Project URL** (cth. `https://abcdxyz.supabase.co`)
   - **anon / public key** atau **publishable key** (`sb_publishable_...`)
3. Dalam folder projek, salin `env.example.json` kepada fail baharu **`env.json`** dan isi:

   ```json
   {
     "SUPABASE_URL": "https://abcdxyz.supabase.co",
     "SUPABASE_ANON_KEY": "kunci-anon-atau-publishable-anda"
   }
   ```

> ⚠️ **JANGAN** sekali-kali letak kunci **service_role / secret** dalam aplikasi.
> `env.json` sudah ada dalam `.gitignore` supaya tidak dimuat naik ke GitHub.

## 5. Jalankan aplikasi

- **VS Code:** pilih konfigurasi **MyBudget** dalam panel *Run and Debug*, kemudian tekan F5.
- **Terminal:**

  ```bash
  flutter run --dart-define-from-file=env.json
  ```

Jika anda nampak skrin "Supabase is not configured", bermakna `env.json` tidak dibaca —
pastikan anda menjalankan dengan konfigurasi di atas.

## 6. Kebenaran Internet untuk APK release (untuk UAT)

Mod debug sudah ada kebenaran internet, tetapi **APK release tidak**. Sebelum membina APK untuk UAT,
buka `android/app/src/main/AndroidManifest.xml` dan tambah baris ini di atas tag `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

---

## Ujian keselamatan pangkalan data (pilihan, untuk tesis)

Folder `supabase/tests/` mengandungi ujian RLS yang telah dijalankan pada PostgreSQL 16 tempatan
(dengan "stub" yang meniru skema `auth` Supabase). Hasilnya ada dalam
`rls_test_output_2026-11-25.txt`. **Jangan jalankan fail ujian ini pada projek Supabase sebenar** —
ia mencipta pengguna palsu.
