---
description: Aturan kerja dan standar pengembangan aplikasi Mobile Flutter SehatYuk (diselaraskan dengan BRD v3.0 dan Aturan Kerja v2.2).
---

# Aturan Kerja Proyek Mobile SehatYuk (Flutter)

Dokumen ini menjadi pedoman wajib untuk seluruh pengerjaan aplikasi mobile **SehatYuk** di workspace ini.

> **Penyelarasan Versi:**
> - **Acuan Domain, Fitur, Rumus & Kontrak Data:** **BRD SehatYuk Padang v4.0** (*Diet Proporsi Ideal TB/BB, Gizi Kuliner Lokal Padang, & Pemantau Gula Harian*).
> - **Acuan Standar Rekayasa, QA, UX & DoD:** **12 Aturan Kerja SehatYuk**.

---

## Konteks & Ruang Lingkup Mobile (Flutter)
- **Platform:** Flutter (Mobile), terintegrasi dengan Backend **Laravel REST API + Sanctum** dan database terpusat (**Supabase PostgreSQL / MySQL**).
- **Fitur Mobile In-Scope (FR-01 s/d FR-09):**
  1. `FR-01`: Autentikasi (Registrasi wajib diarahkan ke halaman Login setelah berhasil, Login, Logout token Sanctum).
  2. `FR-02`: Profil Tubuh (`tinggi_badan_cm`, `berat_badan_kg`, `target_berat_kg`, `usia`, `jenis_kelamin`, `level_aktivitas`, `tujuan_diet`, `alat_masak` slug, `budget_harian_default`).
  3. `FR-03`: Ringkasan hasil kalkulasi IMT Kemenkes RI, rentang BB ideal, target kalori (kkal), target protein (g), batas gula harian (g & sdt), dan target air (ml).
  4. `FR-04`: *Daily Diet & Habit Check-In* (BB harian, air ml, durasi tidur jam, olahraga menit, budget hari itu, chip bahan sehat tersedia — 1 log/user/tanggal).
  5. `FR-05`: Rekomendasi Menu Diet **3-Tier** (Tier 1: Bikin Sendiri dari Stok & Alat; Tier 2: Bikin Sendiri + Tambah Bahan Sehat; Tier 3: Beli Makanan Sehat Terukur).
  6. `FR-06`: Indikator Gula & Informasi Gizi per menu (`kalori_kkal`, `gula_gram` + konversi sendok teh, `protein_gram`, badge warna level gula).
  7. `FR-07`: Pencatatan Makan & Minuman (*Diet Log*) dari katalog maupun input bebas (`waktu_makan`, `porsi` default 1 mengalikan nilai gizi, `kalori_aktual`, `gula_aktual_gram`, `harga_aktual >= 0`).
  8. `FR-08`: Pantauan Kuota Gula (g & sdt), Kalori (kkal), dan Budget dalam 3 status: `Aman`, `Mendekati Batas / Waspada`, dan `Melewati Batas`.
  9. `FR-09`: *Radar Diet & Kebiasaan* in-app non-diagnostik (gula harian ≥ 80% batas, air < 50% setelah pukul 15.00 WIB, tidur kurang dari target, atau belum mencatat makan).

---

## 12 Aturan Kerja Wajib

### 1. Anti-AI Slop & Identitas Visual
- Desain UI simpel, bersih, rapi, dan fungsional; hindari dekorasi klise berlebihan (gradasi ungu-biru berlebihan atau kartu bertumpuk tanpa fungsi).
- Data *mock* hanya diizinkan pada fase penyusunan UI awal. Begitu endpoint API siap, seluruh data *mock* wajib dihapus total dan diganti respons API live.
- **Zero Dead Code:** Bersihkan `import`, variabel, dan widget yang tidak terpakai.
- **Copywriting Non-Diagnostik:** Seluruh teks UI (termasuk Radar Kebiasaan & Indikator Gula) wajib ringkas, suportif, tidak menghakimi, dan **bebas klaim medis/diagnosis**.

### 2. Clean Code & Arsitektur Modular Flutter
- Ikuti konvensi Dart/Flutter standar:
  - `PascalCase` untuk class & widget.
  - `camelCase` untuk variabel & method.
  - `snake_case` untuk nama file Dart serta key JSON API (`budget_awal`, `harga_aktual`, `alat_masak`, `bahan_utama`, `gula_aktual_gram`, dll.).
- Kelompokkan file secara modular per fitur (`auth`, `profile`, `daily_log`, `recommendations`, `food_log`, `radar`) dan hindari abstraksi/wrapper berlebihan yang tidak dibutuhkan untuk MVP.

### 3. Kualitas Fungsi, Isolasi Logika & Error Handling
- **Isolasi Logika Bisnis di Backend:** Kalkulasi utama (IMT, TDEE/Kalori, batas gula, sisa kuota & status, penyaringan Rekomendasi 3-Tier, evaluasi Radar dengan zona waktu lokal/WIB) menjadi sumber kebenaran di Backend Laravel — jangan menduplikasi logika bisnis yang bisa tidak sinkron di Flutter.
- **Explicit Error Handling:** Dilarang keras memakai `try/catch` kosong di Dart. Setiap kegagalan API/jaringan wajib menghasilkan pesan error terstruktur agar UI bisa menampilkan tombol muat ulang (*retry*).
- **Type Safety:** Gunakan tipe data eksplisit di Dart (hindari `dynamic` liar) dan validasi struktur JSON (model/parser yang aman) sebelum dirender ke UI.

### 4. Keamanan, Privasi & Guardrail Non-Medis
- Seluruh endpoint privat wajib mengirim Bearer token **Laravel Sanctum** dan menangani respons `401`/`403` dengan bersih.
- Simpan `BASE_URL` dan konfigurasi lingkungan di `.env` (dilarang hardcode kredensial atau secret).
- **Guardrail Non-Medis:** Dilarang menambahkan fitur diagnosis penyakit (diabetes klinis, GERD, hipertensi, gangguan makan klinis, dehidrasi klinis), resep obat/suplemen, atau terapi medis.

### 5. QA & Adversarial Testing per Modul
Setiap selesai satu modul, wajib tulis dan jalankan pengujian *happy path* serta kasus tepi (*adversarial cases*):
- **Food Log & Kuota:** `harga_aktual = 0` (masak sendiri dari stok), `harga_aktual < 0` (wajib ditolak), `menu_id = null` dengan `nama_makanan` kosong (wajib ditolak), perubahan `porsi` mengalikan gizi akurat, dan kondisi melewati batas gula/kalori/budget tetap tampil jujur tanpa memaksa nilai menjadi 0.
- **Rekomendasi 3-Tier & Slug:** Pengguna memilih `tanpa_alat` (Tier 3 jadi sorotan utama), tidak ada bahan tersedia, bahan cocok sebagian (masuk Tier 2 + daftar bahan kurang), dan input slug di luar daftar baku ditolak.
- **Radar & Auth:** Radar gula ≥ 80%, air < 50% sebelum vs sesudah pukul 15.00 WIB, tidur kurang dari target, belum mencatat makan, serta alur registrasi wajib melewati halaman Login sebelum akses fitur utama.

### 6. UX Mobile & Validasi Terminal Wajib
- **UX Mobile:**
  - Seluruh tombol dan chip bahan/alat wajib memiliki area sentuh nyaman **≥ 44px**.
  - Alur *daily check-in* hingga mencatat `food_log` wajib tuntas dalam **≤ 3 langkah utama**.
- **Validasi Terminal Wajib** sebelum menyatakan modul selesai:
  - `flutter analyze` (0 issues)
  - `flutter test` (semua tes lulus)
  - `flutter build apk --debug` (build sukses tanpa error)

### 7. Pemanfaatan Skill Terpasang
- Cek daftar skill yang relevan di awal pengerjaan modul, aktifkan maksimal 1–3 skill paling relevan (mis. UI/UX, styling, clean code) agar pengerjaan tetap fokus.

### 8. Kontrak Data & Master Slug Baku (Sinkron BRD v3.0)
Input `alat_masak` dan `bahan_utama` / `bahan_tersedia` **dilarang memakai free-text** — wajib menggunakan Master Slug baku berikut:
- `alat_masak`: `rice_cooker`, `teko_listrik`, `kompor`, `wajan`, `blender`, `kulkas`, `tanpa_alat`
- `bahan_utama` / `bahan_tersedia`: `dada_ayam`, `ikan`, `telur`, `tempe`, `tahu`, `sayur_hijau`, `buah_segar`, `oat_gandum`, `beras_merah`, `beras_putih`, `kentang_ubi`, `susu_rendah_lemak`, `bawang_rempah`
- `tujuan_diet`: `turun_bb`, `jaga_bb`, `naik_bb`
- `level_aktivitas`: `ringan`, `sedang`, `aktif`
- `waktu_makan`: `pagi`, `siang`, `malam`, `minuman_camilan`
- `level_gula`: `rendah` (≤ 5 g / Hijau), `sedang` (6–15 g / Kuning), `tinggi` (> 15 g / Merah)
- Konversi visual gula: `1 sendok teh (sdt) ≈ 4 gram gula`.

### 9. Scope Control Ketat (MVP SehatYuk Padang v4.0)
- Selalu baca file terkait sebelum mengedit.
- **In-Scope Tambahan v4.0 (Disepakati Web + Mobile):**
  1. `POST /api/v1/vision/analyze-meal` (*Snap & Cek Gizi* — Hybrid AI Vision di Backend Laravel + Grounding TKPI Kemenkes RI + Isi Piringku + Grade A–D, diizinkan memakai `image_picker` di Flutter).
  2. `GET /api/v1/padang/swap-menus` (*Tukar Menu Padang* + *Setara Olahraga Pantai Padang / GOR H. Agus Salim*).
  3. `POST /api/v1/meal-plan/generate` (*Auto Meal Plan Harian* + ganti per slot waktu makan).
  4. `POST /api/v1/sugar-label/check` (*Cek Label Gula Kemasan* — Anti Jebakan Sajian + Nutri-Grade A–D).
- Tolak seluruh fitur **Out-of-Scope**: chatbot AI generatif, integrasi smartwatch/timbangan Bluetooth, pelacakan stok per gram/kedaluwarsa, *push notification* latar belakang, konsultasi chat dokter, pembayaran e-commerce katering, dan diagnosis klinis.

### 10. Standar 4 State UI & Responsivitas
- Setiap layar Flutter wajib menangani 4 state secara eksplisit:
  1. **Loading**
  2. **Empty** (mis. hasil Tier 1 kosong atau belum ada `food_log` hari ini)
  3. **Error** (pesan jelas + tombol muat ulang)
  4. **Success**
- Pastikan tampilan responsif di berbagai ukuran layar mobile dengan kontras teks terbaca jelas.

### 11. Manajemen Dependensi & Konfigurasi
- Minimalkan penambahan package eksternal baru di `pubspec.yaml` tanpa alasan mendesak.
- Catat setiap variabel lingkungan di `.env.example` dan dokumentasikan cara menjalankan proyek di `README.md`.

### 12. Pengerjaan Bertahap & Definition of Done (DoD)
Kerjakan modul secara bertahap dan sinkron dengan kontrak API Backend Laravel. Setiap modul dianggap selesai (**DoD**) hanya jika memenuhi:
1. Fitur tetap dalam batas scope MVP (`FR-01` s/d `FR-09` untuk Mobile) dan sesuai `AC-01` s/d `AC-05`.
2. Alat & bahan memakai Master Slug baku BRD v3.0, bebas *free-text* dan bebas sisa *mock* pasca-integrasi.
3. Copywriting & perilaku UI bebas klaim diagnosis medis.
4. Token Sanctum & penanganan `401`/`403` teruji.
5. Kasus tepi QA (*adversarial cases*) lolos tes.
6. `flutter analyze`, `flutter test`, dan `flutter build apk --debug` hijau.
