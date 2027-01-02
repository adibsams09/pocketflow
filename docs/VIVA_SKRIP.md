# Panduan Viva: SemSaver

*Design and Development of a Personal Financial Budget Management and Tracking Application*

Angka dalam dokumen ini disemak pada 31/12/2026. Tempat bertanda **[ISI]** perlu dilengkapkan oleh anda.

**Kandungan**
1. Ringkasan satu minit
2. Fasa pembinaan
3. Skrip pembentangan (lebih kurang 10 minit)
4. Skrip demo (lebih kurang 5 minit)
5. Penjelasan teknikal yang perlu anda faham
6. Soalan panel dan cadangan jawapan
7. Angka penting
8. Semakan sebelum viva
9. Skrip poster (lebih kurang 2 minit)

---

## 1. Ringkasan satu minit

Hafal bahagian ini. Jika panel berkata "ceritakan projek anda secara ringkas", inilah jawapannya.

> SemSaver ialah aplikasi Android untuk membantu pelajar universiti di Malaysia mengurus wang sepanjang semester. Kebanyakan aplikasi bajet dibina untuk orang bergaji bulanan, sedangkan pelajar menerima wang secara tidak sekata, contohnya PTPTN sekali satu semester atau elaun daripada keluarga. SemSaver menukar wang itu kepada satu angka yang mudah: berapa yang boleh dibelanjakan hari ini supaya cukup sampai hujung semester. Apabila baki mula rendah, aplikasi memberi amaran awal. Ia dibina dengan Flutter dan Supabase, dalam Bahasa Melayu dan Inggeris.

---

## 2. Fasa pembinaan

Dalam catatan kerja, projek ini ada banyak fasa kecil (0 hingga 7). Untuk viva, ia disusun menjadi **8 fasa** supaya mudah diikuti.

| Fasa | Nama | Tarikh | Hasil utama |
|---|---|---|---|
| 1 | Analisis dan asas | 25–26 Nov 2026 | Audit prototaip, pangkalan data, log masuk, profil pelajar |
| 2 | Dashboard pelajar | 26–27 Nov 2026 | Elaun, semester, had harian, Survival Mode |
| 3 | Transaksi dan bajet | 27–28 Nov 2026 | Rekod wang, bajet bulanan, amaran, transaksi berulang |
| 4 | Bantuan dan kemudahan guna | 29 Nov – 1 Dis 2026 | Kongsi belanja, notifikasi, Quick Add, wizard, laporan |
| 5 | Literasi dan bajet automatik | 1–3 Dis 2026 | 12 topik Learn, kuiz, bajet dan sasaran simpanan automatik |
| 6 | Keselamatan | 4–7 Dis 2026 | Ujian pengasingan data, tukar kata laluan, padam akaun |
| 7 | Reka bentuk dan dwibahasa | 21–30 Dis 2026 | Nama SemSaver, tema gelap, BM dan Inggeris, gambar profil |
| 8 | Penilaian pengguna | Persediaan bermula 7 Dis 2026 | Borang SUS dan pelan UAT siap; dapatan 30 responden (2/1/2027) |

**Kaitan dengan Model Waterfall dalam Bab 3:**

| Fasa Waterfall | Fasa pembinaan |
|---|---|
| Analisis | Kajian literatur, analisis 5 aplikasi, dan audit prototaip (fasa 1) |
| Reka bentuk | Pangkalan data (fasa 1) dan antara muka (fasa 7) |
| Pembangunan | Fasa 1 hingga 7 |
| Pelaksanaan | Responden menggunakan aplikasi (fasa 8) |
| Penilaian | SUS dan UAT (fasa 8) |

### Fasa 1: Analisis dan asas
- **Masalah:** projek bermula dengan prototaip yang hanya ada rupa. Semua data ditulis terus dalam kod dan butang log masuk tidak menyemak apa-apa.
- **Dibina:** 11 jadual pangkalan data, pendaftaran dan log masuk sebenar, profil pelajar.
- **Kenapa dahulu:** ciri lain semuanya bergantung pada data dan akaun yang betul.

### Fasa 2: Dashboard pelajar
- **Masalah:** pelajar tahu jumlah wang yang diterima, tetapi tidak tahu had belanja sehari.
- **Dibina:** Allowance Tracker, Semester Overview, Spending Insights, Savings Goals dan Survival Mode.
- **Kenapa penting:** inilah ciri unik projek.

### Fasa 3: Transaksi dan bajet
- **Masalah:** had harian hanya tepat jika perbelanjaan direkod.
- **Dibina:** tambah, edit, padam dan cari transaksi; bajet bulanan; amaran pada 80%, 100% dan terlebih; transaksi berulang.
- **Penemuan:** ujian menunjukkan pautan antara rekod tidak menyemak pemilik. Ini dibaiki dengan *trigger* di pangkalan data.

### Fasa 4: Bantuan dan kemudahan guna
- **Masalah:** semasa mencuba aplikasi, terlalu banyak perkara perlu ditaip.
- **Dibina:** Quick Add, cadangan kategori, elaun yang diperbaharui sendiri, wizard 3 langkah, kalkulator kongsi belanja, notifikasi Android, laporan bulanan.

### Fasa 5: Literasi dan bajet automatik
- **Masalah:** merekod wang sahaja tidak mengajar cara mengurus wang, dan menetapkan bajet sendiri agak sukar.
- **Dibina:** 12 topik dengan 60 soalan kuiz, bajet automatik, cadangan simpanan, unjuran hujung semester.
- **Pembetulan reka bentuk:** bajet automatik untuk setiap kategori dibuang kerana menyesakkan skrin. Kini hanya had keseluruhan yang automatik.

### Fasa 6: Keselamatan
- **Masalah:** data kewangan ialah data peribadi.
- **Dibina:** 80 semakan pengasingan data (semua lulus), tukar kata laluan, padam akaun.
- **Penemuan:** dua kelemahan pemilikan data ditemui melalui ujian ini dan dibaiki dalam migration 0009.

### Fasa 7: Reka bentuk dan dwibahasa
- **Masalah:** rupa skrin tidak seragam, dan bahasa Inggeris sahaja kurang sesuai untuk semua pelajar.
- **Dibina:** nama dan logo SemSaver (nama awal MyBudget, kemudian PocketFlow, dan SemSaver sejak 30/12/2026), tema gelap, komponen yang seragam, dua bahasa, avatar dan gambar profil.

### Fasa 8: Penilaian pengguna
- **Disediakan:** 8 tugasan untuk responden, 36 kes ujian fungsi, dan soal selidik yang mengandungi 10 item SUS.
- **Dapatan (30 responden, 2/1/2027):** SUS 75.8 daripada 100; min UAT 4.65 (antara muka), 4.66 (keberkesanan) dan 4.59 (kepuasan) daripada 5.
- **Komen pengguna:** antara muka boleh dicantikkan lagi.
- **Sasaran:** Bab 3 menetapkan 30 hingga 50 responden, jadi sasaran minimum sudah dicapai. Kemas kini angka jika respons bertambah.

---

## 3. Skrip pembentangan (lebih kurang 10 minit)

Ayat dalam petikan boleh disebut terus. Tukar kepada gaya percakapan anda sendiri.

### Slaid 1: Pengenalan (30 saat)
> Assalamualaikum dan salam sejahtera kepada panel penilai dan penyelia. Saya Muhammad Adib bin Samsuri, dari program Ijazah Sarjana Muda Pendidikan (Teknologi Maklumat). Tajuk projek saya ialah *Design and Development of a Personal Financial Budget Management and Tracking Application*. Aplikasi ini saya namakan SemSaver.

### Slaid 2: Masalah (1 minit)
> Pelajar universiti menerima wang secara berbeza daripada orang bekerja. Ada yang menerima PTPTN sekali satu semester, ada yang menerima elaun keluarga setiap bulan, dan ada yang bekerja sambilan.
>
> Masalahnya, jumlah yang besar pada awal semester nampak banyak, tetapi perlu bertahan beberapa bulan. Kebanyakan aplikasi bajet pula dibuat ikut kitaran gaji bulanan. Jadi persoalan yang saya cuba jawab ialah: berapa yang pelajar boleh belanja hari ini supaya wang cukup sampai hujung semester?

> Dalam Bab 1, saya mengenal pasti empat masalah. Pertama, belanja impulsif, kerana bayaran digital menjadikan pembelian terlalu mudah. Kedua, tiada rekod yang sistematik. Ketiga, aplikasi sedia ada terlalu kompleks untuk pengguna baharu. Keempat, tiada amaran awal sebelum bajet terlebih.

*Sokongan kajian (Bab 2): Andanaa dan Yuniningsih (2023) mendapati FinTech memudahkan transaksi, tetapi boleh meningkatkan pembelian impulsif jika tiada kawalan.*

### Slaid 3: Objektif (45 saat)
> Projek ini mempunyai lima objektif.
>
> Pertama, mengenal pasti keperluan pengguna dan isu pengurusan kewangan dalam kalangan pelajar universiti. Kedua, mereka bentuk antara muka, pangkalan data dan aliran navigasi. Ketiga, membangunkan aplikasi menggunakan Flutter dan Supabase. Keempat, melaksanakan aplikasi kepada pengguna sasaran melalui sesi pengujian terkawal. Kelima, menilai kebolehgunaan melalui SUS dan penerimaan melalui UAT.

*Ini ringkasan. Ayat penuh ada dalam Bab 1, bahagian 1.4.*

### Slaid 4: Penyelesaian (1 minit)
> SemSaver memberi tumpuan kepada dua perkara: perancangan ikut semester dan pengurusan elaun.
>
> Pelajar memasukkan elaun, tarikh semester, yuran dan bil. Aplikasi menolak semua kos tetap, kemudian membahagikan baki dengan hari yang tinggal. Hasilnya satu angka had harian di skrin utama.
>
> Jika perbelanjaan terlalu laju, Survival Mode akan muncul dan mencadangkan bahagian yang boleh dikurangkan.

### Slaid 5: Teknologi dan seni bina (1 minit)
> Aplikasi ini dibina dengan Flutter dan bahasa Dart. Untuk pengesahan pengguna dan pangkalan data, saya menggunakan Supabase, yang berasaskan PostgreSQL.
>
> Kod disusun mengikut lapisan. Skrin hanya memaparkan maklumat. Provider mengurus keadaan aplikasi. Repository pula mengurus capaian ke pangkalan data. Dengan susunan ini, pengiraan boleh diuji secara berasingan tanpa membuka aplikasi.

### Slaid 6: Fasa pembinaan (2 minit)
> Kajian ini menggunakan Model Waterfall, iaitu analisis, reka bentuk, pembangunan, pelaksanaan dan penilaian. Kerja pembinaan pula saya bahagikan kepada lapan fasa kecil.
>
> Fasa pertama ialah asas, iaitu pangkalan data dan log masuk. Fasa kedua ialah dashboard pelajar, yang menjadi ciri unik projek ini. Fasa ketiga menambah transaksi, bajet dan amaran.
>
> Selepas mencuba aplikasi pada telefon, saya dapati terlalu banyak perkara perlu ditaip. Jadi fasa keempat memberi tumpuan kepada kemudahan guna, seperti Quick Add dan wizard persediaan.
>
> Fasa kelima menambah literasi kewangan dan bajet automatik. Fasa keenam ialah keselamatan data. Fasa ketujuh menyeragamkan reka bentuk serta menambah dwibahasa. Fasa terakhir ialah penilaian bersama pengguna.
>
> Pada fasa pembinaan, saya menyemak kod, menjalankan ujian dan mencuba ciri utama pada telefon sebelum bergerak ke bahagian seterusnya.

### Slaid 7: Demo (5 minit)
> Sekarang saya tunjukkan aplikasi ini secara langsung.

*Ikut skrip demo di bahagian 4.*

### Slaid 8: Keselamatan (1 minit)
> Data kewangan ialah data peribadi, jadi setiap jadual pengguna dilindungi Row Level Security. Peraturan ini berada di pangkalan data, bukan hanya dalam aplikasi. Walaupun seseorang cuba memintas aplikasi, pangkalan data tetap menolak permintaan untuk data pelajar lain.
>
> Saya menjalankan 80 semakan pengasingan data antara akaun pada pangkalan data ujian, dan kesemuanya lulus. Ujian ini turut menemui dua kelemahan, yang telah saya baiki.

### Slaid 9: Pengujian (1 minit)
> Projek ini mempunyai 386 ujian automatik dan kesemuanya lulus. Ujian ini merangkumi pengiraan kewangan, pengesahan borang dan paparan skrin dalam dua bahasa.
>
> Untuk penilaian pengguna, saya menggunakan System Usability Scale atau SUS, bersama User Acceptance Testing.

> Dapatan daripada 30 responden menunjukkan skor SUS 75.8, iaitu melebihi purata umum 68. Bagi UAT, purata keberkesanan ialah 4.66 daripada 5, antara muka 4.65 dan kepuasan 4.59. Daripada semua jawapan UAT, 95 peratus ialah setuju atau sangat setuju.
>
> Sasaran saya ialah 30 hingga 50 responden, jadi sasaran minimum telah dicapai.

*Kemas kini angka jika respons bertambah. Sebut "melebihi purata", bukan "75.8 peratus".*

### Slaid 10: Had dan cadangan (45 saat)
> Aplikasi ini masih ada had. Buat masa ini ia dibina dan diuji untuk Android sahaja. Ia memerlukan internet untuk menyimpan data, dan pengguna perlu merekod perbelanjaan sendiri kerana ia tidak bersambung dengan bank.
>
> Untuk kajian lanjutan, saya mencadangkan versi iOS, simpanan separa automatik ke dalam matlamat, dan notifikasi daripada pelayan.

### Slaid 11: Penutup (20 saat)
> Kesimpulannya, SemSaver membantu pelajar menukar wang satu semester kepada keputusan harian yang mudah. Sekian, terima kasih. Saya bersedia menerima soalan.

---

## 4. Skrip demo (lebih kurang 5 minit)

Guna **akaun demo** dengan data contoh, bukan akaun peribadi. Setiap langkah ada apa yang ditekan dan apa yang disebut.

| Langkah | Tekan | Sebut |
|---|---|---|
| 1 | Buka Home | "Gelang emas ialah wang yang tinggal, gelang teal ialah masa yang tinggal. Jika emas lebih pendek daripada teal, pelajar berbelanja lebih laju daripada masa." |
| 2 | Tekan Hari, Minggu, Bulan | "Had belanja yang sama boleh dilihat ikut hari, minggu atau bulan." |
| 3 | Tambah → perbelanjaan, RM 8, pilih kategori, simpan | "Rekod pantas hanya perlukan jumlah dan kategori. Perhatikan baki terus berubah." |
| 4 | Tab Bajet | "Bajet dikira automatik daripada elaun, bil dan simpanan. Garis putih ialah hari ini." |
| 5 | Buka "Cara pengiraan" | "Pelajar boleh lihat bagaimana angka itu dikira." |
| 6 | Tab Laporan | "Ini ringkasan pendapatan, perbelanjaan dan kategori paling banyak." |
| 7 | Profil → Elaun, kemudian buka butiran Survival Mode pada kad elaun | "Bahagian ini menunjukkan sama ada wang cukup sehingga elaun seterusnya." |
| 8 | Profil → Literasi kewangan, buka satu topik | "Setiap topik ada artikel pendek dan lima soalan kuiz." |
| 9 | Profil → Bahasa, tukar BM/EN | "Seluruh aplikasi bertukar bahasa. Isi artikel dikekalkan dalam Bahasa Melayu." |

**Elakkan semasa demo:** jangan tanda notifikasi sebagai dibaca. Pada versi semakan 31/12/2026 masih ada pepijat paparan: kemajuan Learn dan kad bajet automatik hilang sehingga data dimuat semula. Jika berlaku, tarik skrin Home ke bawah untuk muat semula. Data tidak hilang.

**Pelan sandaran:** sediakan rakaman skrin demo. Mockup dalam `build/mockup/` juga boleh ditunjukkan jika internet bermasalah.

---

## 5. Penjelasan teknikal yang perlu anda faham

### 5.1 Aliran data

```
Skrin  →  Provider  →  Repository  →  Supabase (PostgreSQL)
```

**Contoh:** pelajar menyimpan RM 8.
1. Skrin Quick Add menghantar maklumat kepada `DashboardProvider`.
2. Provider meminta `TransactionRepository` menyimpan rekod.
3. Supabase menyemak pemilik rekod, kemudian menyimpannya.
4. Provider memuat semula data dan mengira semula baki, bajet dan amaran.
5. Home memaparkan angka baharu.

### 5.2 Had harian

```
Had harian = baki wang ÷ hari yang tinggal
```

**Contoh:** elaun RM 900 untuk 30 hari.
- Had asal: RM 900 ÷ 30 = **RM 30 sehari**
- Selepas 10 hari, RM 660 sudah dibelanjakan. Baki RM 240, tinggal 20 hari.
- Had baharu: RM 240 ÷ 20 = **RM 12 sehari**

### 5.3 Survival Mode

Aplikasi membandingkan had harian sekarang dengan had asal.

| Tahap | Syarat |
|---|---|
| Healthy | 85% atau lebih |
| Caution | Kurang daripada 85% |
| Survival | Kurang daripada 50% |
| Critical | Wang sudah habis |

Dalam contoh tadi, 12 ÷ 30 = **40%**, jadi tahapnya **Survival**.

**Duit mana yang dikira?** Aplikasi menyemak kedua-dua sumber ini, kemudian menggunakan **tahap yang lebih teruk**:

| Sumber | Dikira sehingga |
|---|---|
| Elaun semasa, jika belum sampai tarikh elaun seterusnya | Tarikh elaun seterusnya |
| Pelan semester yang sedang berjalan | Akhir semester |

Cara kiraannya sama untuk kedua-duanya. Ini penting kerana elaun boleh nampak mencukupi, sedangkan pelan semester turut mengasingkan yuran, bil dan simpanan. Jika kedua-duanya pada tahap amaran yang sama, had harian yang lebih rendah digunakan.

**Contoh pelan semester:** wang semester RM 3,000, ditolak yuran RM 500, asrama RM 400 dan simpanan kecemasan RM 300. Baki boleh dibelanja ialah RM 1,800 untuk 120 hari.
- Had asal: RM 1,800 ÷ 120 = **RM 15 sehari** (RM 105 seminggu)
- Selepas 60 hari, RM 1,400 sudah dibelanjakan. Baki RM 400, tinggal 60 hari.
- Had baharu: RM 400 ÷ 60 = **RM 6.67 sehari**
- 6.67 ÷ 15 = **44%**, jadi tahapnya **Survival**.

**Tiada had RM yang tetap** untuk sehari atau seminggu, kerana elaun setiap pelajar berbeza. Contoh elaun RM 900 untuk 30 hari (had asal RM 30 sehari):

| Masa selepas terima elaun | Caution jika jumlah belanja melebihi | Survival jika jumlah belanja melebihi |
|---|---|---|
| Hari pertama | RM 135 | RM 450 |
| 7 hari | RM 313 | RM 555 |
| 10 hari | RM 390 | RM 600 |
| 20 hari | RM 645 | RM 750 |

**Cara keluar:** tahap dikira semula setiap kali data berubah. Ia pulih apabila pelajar berjimat beberapa hari, merekod pendapatan tambahan atau merekod elaun baharu. Aplikasi tidak menyekat perbelanjaan; ia hanya memberi amaran dan cadangan.

### 5.4 Bajet automatik

```
Bajet bulanan = wang sebulan − simpanan
```

- Wang sebulan mengambil kira elaun, yuran, bil bulanan dan pendapatan tambahan.
- Cadangan simpanan ialah **10%**, tetapi tidak melebihi had yang munasabah selepas keperluan.
- Jika matlamat simpanan memerlukan lebih banyak, jumlah matlamat digunakan, sehingga had separuh wang bulan itu.
- Jika pelajar mengubah bajet sendiri, aplikasi tidak menimpanya.

### 5.5 Wang disimpan dengan tepat
Aplikasi mengira dalam **sen**, iaitu nombor bulat. RM 12.50 dikira sebagai 1250. Ini mengelakkan ralat perpuluhan komputer. Di pangkalan data, jenis `numeric(12,2)` digunakan.

### 5.6 Row Level Security (RLS)
Bayangkan sebuah bangunan dengan banyak loker. Log masuk ialah kad untuk masuk ke bangunan. RLS pula memastikan kad itu hanya membuka loker sendiri. Peraturannya: rekod hanya boleh dicapai jika `user_id` sama dengan pengguna yang sedang log masuk.

### 5.7 Migration
Migration ialah fail bernombor yang merekod setiap perubahan struktur pangkalan data. Projek ini ada 11 fail. Fail yang sudah dijalankan tidak diubah; perubahan baharu dibuat dalam fail baharu supaya sejarahnya jelas.

---

## 6. Soalan panel dan cadangan jawapan

### Tentang idea

**Apa beza aplikasi ini dengan aplikasi bajet lain?**
> Fokusnya ialah semester dan elaun pelajar, bukan gaji bulanan. Aplikasi mengambil kira yuran, bil dan tarikh akhir semester, kemudian memberi had harian. Ada juga Survival Mode dan kandungan literasi kewangan untuk pelajar Malaysia.

*Sokong dengan Jadual 2.7: daripada Money Manager, Wallet, Money Lover, Spendee dan Goodbudget, tiada satu pun yang ditanda mempunyai literasi kewangan, dan hanya Money Lover ditanda mempunyai notifikasi bajet.*

**Kenapa hanya untuk pelajar universiti?**
> Supaya masalah yang diselesaikan jelas. Kategori, sumber wang seperti PTPTN dan kiraan semester semuanya dibina untuk keadaan pelajar.

**Kenapa pengguna perlu rekod sendiri, bukan sambung ke bank?**
> Sambungan ke bank memerlukan kebenaran dan keselamatan yang di luar skop FYP. Sebagai ganti, saya memudahkan rekod melalui Quick Add, cadangan kategori dan transaksi berulang.

### Tentang teknologi

**Kenapa Flutter?**
> Satu kod boleh digunakan untuk Android dan iOS pada masa depan, dan sesuai untuk membina antara muka yang seragam. Buat masa ini saya hanya membina dan menguji versi Android.

**Kenapa Supabase, bukan Firebase?**
> Data kewangan mempunyai banyak hubungan, contohnya transaksi dengan kategori dan elaun dengan semester. Supabase menggunakan PostgreSQL, iaitu pangkalan data hubungan, dan menyediakan Row Level Security.

**Kenapa Provider?**
> Ia ringan, mudah difahami dan mencukupi untuk saiz projek ini.

**Adakah aplikasi ini menggunakan AI?**
> Tidak. Cadangan kategori, corak perbelanjaan dan bajet semuanya menggunakan peraturan. Kelebihannya, setiap keputusan boleh diterangkan dan diuji.

**Adakah anda menggunakan alat AI semasa membangunkan projek?**
> **[ISI dengan jujur mengikut cara kerja sebenar dan garis panduan UPSI]**

*Contoh jika tepat:* "Ya, saya menggunakan pembantu AI untuk membantu menulis dan menyemak kod. Saya menentukan keperluan, meluluskan reka bentuk, mencuba aplikasi pada telefon dan membuat keputusan akhir." Pastikan anda boleh menerangkan kod yang ditunjukkan. Sejarah Git dan fail projek ini memang menyebut penggunaan pembantu AI, jadi jangan menafikannya.

**Bolehkah aplikasi digunakan tanpa internet?**
> Artikel Learn disimpan dalam aplikasi. Tetapi data kewangan memerlukan internet untuk dimuat dan disimpan. Ini salah satu had projek.

### Tentang pengiraan

**Bagaimana anda memilih had 85% dan 50%?**
> Ini ialah peraturan reka bentuk untuk projek ini, bukan nilai daripada kajian. Tujuannya memberi amaran awal dan amaran serius. Kajian lanjutan boleh melaraskannya berdasarkan data pengguna sebenar.

**Berapa had belanja sehari atau seminggu sebelum masuk Survival Mode?**
> Tiada had RM yang tetap, kerana elaun setiap pelajar berbeza. Survival Mode aktif apabila had harian sekarang kurang daripada 50% had asal. Contohnya, had asal RM 30 sehari, jadi ia aktif apabila had sekarang jatuh bawah RM 15 sehari. Belanja lebih pada satu hari tidak semestinya mengaktifkannya, kerana aplikasi melihat baki dan hari yang tinggal.

**Apa kaitan Survival Mode dengan pelan semester?**
> Aplikasi menyemak elaun semasa dan pelan semester, kemudian menggunakan tahap yang lebih teruk. Contohnya, baki elaun mungkin nampak mencukupi, tetapi sebahagiannya perlu untuk yuran dan bil semester. Dalam keadaan itu, amaran dibuat berdasarkan pelan semester.

**Kenapa simpanan 10%?**
> Ia cadangan permulaan yang sederhana untuk pelajar dan boleh diubah. Aplikasi juga memberi amaran jika sasaran terlalu tinggi berbanding keperluan.

**Bagaimana mengelakkan elaun dikira dua kali?**
> Rekod elaun dipautkan dengan rekod pendapatannya. Semasa mengira pendapatan tambahan, aplikasi mengecualikan rekod yang dipautkan itu.

**Apa jadi jika bil RM 100 dibahagi tiga orang?**
> Setiap orang membayar RM 33.33 dan masih ada baki satu sen. Aplikasi memaklumkan bahawa seorang perlu membayar RM 33.34 supaya jumlahnya tepat.

### Tentang keselamatan

**Bagaimana anda melindungi data pengguna?**
> Kata laluan diurus oleh Supabase Auth, dan aplikasi tidak menyimpannya dalam jadual saya. Setiap jadual pengguna dilindungi RLS. Kunci pentadbir tidak diletakkan dalam aplikasi. Pengguna juga boleh memadam akaun dan semua datanya.

**Kunci Supabase ada dalam aplikasi. Bukankah itu bahaya?**
> Kunci itu ialah kunci awam yang memang direka untuk aplikasi. Ia tidak memberi akses penuh kerana RLS tetap menyemak setiap permintaan. Kunci yang berbahaya ialah *service role key*, dan ia tidak pernah diletakkan dalam aplikasi.

**Kenapa anda menjalankan aplikasi dengan `env.json`?**
> Saya menggunakan `env.json` untuk mengasingkan tetapan sambungan Supabase daripada kod. Fail ini mengandungi URL projek dan kunci awam, dan ia tidak dimasukkan ke dalam Git. Kalau saya mahu bertukar ke projek Supabase lain, saya hanya perlu ubah satu fail tanpa menyentuh kod.

*Arahan:* `flutter run --dart-define-from-file=env.json`. *Nilainya diterima di* `lib/config/env.dart:12` *dan digunakan di* `lib/main.dart:31`.

**Adakah kunci dalam `env.json` tidak boleh dilihat orang?**
> Masih boleh, kerana nilainya dimasukkan ke dalam APK semasa dibina. Tetapi itu kunci awam. Data dilindungi oleh log masuk dan Row Level Security, bukan dengan menyembunyikan kunci.

*Jangan jawab "kunci itu disulitkan" atau "tiada siapa boleh nampak", kerana itu tidak benar.*

**Kalau begitu, kenapa tidak tulis terus dalam kod?**
> Supaya tetapan dan kod berasingan, mudah ditukar, dan kunci tidak termasuk dalam Git secara tidak sengaja.

**Bagaimana orang lain boleh menjalankan projek ini?**
> Saya sediakan `env.example.json` sebagai contoh. Mereka salin fail itu, namakan `env.json`, dan masukkan tetapan Supabase sendiri.

*Ayat ringkas untuk diingat: `env.json` memisahkan tetapan daripada kod; RLS yang melindungi data.*

**Bolehkah anda sebagai pembangun melihat data pengguna?**
> Ya, sebagai pentadbir pangkalan data saya mempunyai akses teknikal untuk penyelenggaraan. Perkara ini dinyatakan dalam skrin Privasi dan keselamatan.

### Tentang pengujian

**Bagaimana anda tahu pengiraan betul?**
> Pengiraan diasingkan daripada paparan dan diuji secara automatik, termasuk kes seperti wang habis, tarikh sudah lepas dan jumlah sifar.

**Apa itu SUS dan kenapa memilihnya?**
> SUS ialah soal selidik 10 item yang menghasilkan skor 0 hingga 100. Ia ringkas dan digunakan secara meluas. Skor sekitar 68 biasanya dianggap purata.

*Skor SUS bukan peratus. Jangan sebut "75.8 peratus"; sebut "skor 75.8".*

**Berapa responden dan bagaimana dipilih?**
> Sasaran saya ialah 30 hingga 50 orang. Mereka pelajar universiti dan golongan muda berumur 18 hingga 30 tahun yang mempunyai telefon Android dan pernah mengurus kewangan sendiri. Seramai 30 orang telah menjawab, jadi sasaran minimum telah dicapai.

**Skor SUS anda 75.8. Adakah itu baik?**
> Ya, skor 75.8 melebihi purata umum 68. Sebanyak 22 daripada 30 responden memberi skor melebihi 68. Masih ada ruang untuk ditambah baik, dan dengan 30 responden, keputusan ini belum boleh mewakili semua pelajar universiti.

**Kenapa UAT 95 peratus tetapi skor SUS hanya 75.8?**
> Kedua-duanya ukuran yang berbeza: 95 peratus ialah bahagian jawapan yang setuju, manakala SUS ialah skor daripada 100. SUS juga mempunyai soalan positif dan negatif secara berselang-seli. Lima daripada 30 responden memberi jawapan yang sama untuk semua 10 soalan SUS, dan corak itu sentiasa menghasilkan skor 50. Saya mengekalkan semua respons dan melaporkannya sebagai batasan data, bukan membuangnya.

**Bagaimana data dianalisis?**
> Menggunakan statistik deskriptif: kekerapan, peratusan, min dan sisihan piawai, seperti dalam Bab 3.

*Bab 3 menyebut SPSS. Angka di sini dikira terus daripada Google Sheet, jadi sahkan semula dalam SPSS sebelum viva.*

**Apa metodologi pembangunan anda?**
> Model Waterfall, dengan lima fasa: analisis, reka bentuk, pembangunan, pelaksanaan dan penilaian. Semasa pembangunan, kerja dibahagi kepada bahagian kecil: bina, uji, cuba pada telefon, kemudian baiki.

**Bab 3 menyebut lima jadual, kenapa aplikasi ada 12?**
> Bab 3 menerangkan jadual utama pada peringkat reka bentuk, iaitu Users, Income, Expenses, Budget dan Savings. Semasa pembangunan, pendapatan dan belanja digabungkan dalam satu jadual `transactions`, dan jadual lain ditambah untuk elaun, semester, kuiz dan notifikasi.

**Kenapa Bab 3 menyebut MyBudget?**
> MyBudget ialah nama awal prototaip. Nama akhir aplikasi ialah SemSaver.

### Tentang cabaran

**Apa cabaran paling besar?**
> Memastikan wang tidak dikira dua kali. Contohnya, yuran sudah ditolak dalam pelan semester, tetapi pelajar mungkin merekod pembayarannya juga. Saya menyelesaikannya dengan mengecualikan kategori yang sudah dirancang dan menambah ujian automatik.

**Apa yang anda ubah selepas mencuba aplikasi?**
> Pada mulanya bajet automatik dibuat untuk setiap kategori. Ia menyesakkan skrin dan tidak sesuai dengan semua pelajar. Saya menukarnya supaya hanya had keseluruhan yang automatik.

**Jika diberi masa lagi, apa yang anda akan tambah?**
> Versi iOS, simpanan separa automatik ke matlamat dan notifikasi daripada pelayan.

### Jika tidak tahu jawapannya
> Terima kasih atas soalan itu. Saya belum mengkaji bahagian tersebut dalam projek ini. Berdasarkan pemahaman saya, **[jawapan ringkas]**, dan saya boleh masukkan sebagai cadangan kajian lanjutan.

---

## 7. Angka penting

| Perkara | Angka |
|---|---|
| Ujian automatik | 386, semua lulus (01/01/2027); tidak dipaparkan dalam poster A3 V2 |
| `flutter analyze` | Tiada isu |
| Semakan pengasingan data | 80 daripada 80 lulus (4/12/2026, pangkalan data ujian) |
| Jadual pangkalan data | 12 |
| Migration | 11 |
| Fail Dart dalam `lib/` | 137 fail, lebih kurang 24,000 baris |
| Topik Learn | 12 topik, 60 soalan kuiz |
| Bahasa | 2 (Bahasa Melayu dan Inggeris) |
| Kes ujian UAT | 36 kes, 8 tugasan responden |
| Responden | 30 setakat 2/1/2027 (sasaran 30 hingga 50) |
| Skor SUS | 75.8 daripada 100 (sisihan piawai 16.22) |
| Min UAT | Antara muka 4.65, keberkesanan 4.66, kepuasan 4.59 |
| Jawapan UAT | Sangat setuju 68%, setuju 27%, tidak pasti 4%, tidak setuju 0.2% |

**Tentang 80 semakan:** ia dibuat sebelum ciri gambar profil ditambah. Ujian pengasingan gambar profil belum dijalankan. Jangan kata semakan itu meliputi gambar.

---

## 8. Semakan sebelum viva

**Dokumen**
- [ ] Lengkapkan semua tempat bertanda **[ISI]**
- [ ] Tukar "MyBudget" dalam Bab 3 kepada SemSaver, atau nyatakan ia nama awal
- [ ] Kemas kini senarai jadual pangkalan data dalam Bab 3
- [x] Kemas kini angka SUS dan UAT dalam skrip serta poster (30 responden, 2/1/2027)
- [ ] Sahkan angka SUS dan UAT dalam SPSS
- [ ] Letak kod QR dalam poster A3 V2 dan uji imbasannya
- [ ] Kemas kini Bab 4 jika masih menyebut "MyBudget", 113 fail Dart atau migration hingga 0009

**Aplikasi**
- [ ] Pasang APK terbaharu dan log masuk ke akaun demo
- [ ] Buka projek Supabase sehari sebelum viva; projek percuma boleh dijeda jika lama tidak digunakan
- [ ] Sediakan elaun, pelan semester dan sekurang-kurangnya 10 transaksi contoh
- [ ] Uji internet di bilik viva, dan sediakan hotspot
- [ ] Rakam demo sebagai sandaran

**Latihan**
- [ ] Berlatih dengan jam randik sekurang-kurangnya tiga kali
- [ ] Terangkan had harian dan RLS tanpa melihat skrip
- [ ] Minta rakan bertanya soalan di bahagian 6 secara rawak

---

## 9. Skrip poster (lebih kurang 2 minit)

Guna bahagian ini jika juri datang ke poster anda. Tunjuk bahagian poster sambil bercakap.

| Tunjuk | Sebut |
|---|---|
| Tajuk dan telefon | "Ini SemSaver, aplikasi bajet Android untuk pelajar universiti." |
| 01 Pernyataan Masalah | "Ada empat masalah: belanja impulsif, tiada rekod, aplikasi terlalu kompleks, dan tiada amaran awal." |
| 05A Keunikan | "Kebanyakan aplikasi ikut gaji bulanan. SemSaver ikut semester. Contohnya, baki RM 2,200 dibahagi 81 hari menjadi RM 27.16 sehari." |
| Lima halaman utama | "Pelajar melihat had itu di Utama, merekod di Transaksi, mengawal di Bajet, menyemak di Laporan, dan mengurus elaun serta semester di Profil." |
| 04 Perbandingan | "Berbanding lima aplikasi lain, SemSaver menggabungkan ketujuh-tujuh ciri ini, termasuk literasi kewangan." |
| 03 Metodologi | "Saya menggunakan Model Waterfall dengan lima fasa." |
| 05D Seni Bina & Keselamatan | "Pelajar log masuk melalui Supabase, dan pangkalan data hanya membenarkan mereka melihat rekod sendiri. Sebanyak 80 semakan pengasingan data lulus." |
| 06 SUS dan UAT | "Daripada 30 responden, skor SUS ialah 75.8, melebihi purata umum 68. Bagi UAT, 95 peratus jawapan ialah setuju atau sangat setuju." |
| 09 Cadangan Lanjutan | "Seterusnya, saya mencadangkan versi iOS, simpanan separa automatik dan notifikasi daripada pelayan." |
| 10 Kesimpulan | "Kesimpulannya, satu platform yang memberi amaran awal dan sesuai dengan cara pelajar menerima wang. Boleh saya tunjukkan demo?" |

**Jika hanya ada 30 saat:** tunjuk 05A sahaja, sebut RM 2,200 ÷ 81 hari = RM 27.16 sehari, kemudian terus buka aplikasi.

**Beza dua jenis ujian:** 386 ialah ujian kod automatik, yang tidak dipaparkan dalam poster. SUS dan UAT ialah penilaian oleh pengguna. Jangan campurkan kedua-duanya.
