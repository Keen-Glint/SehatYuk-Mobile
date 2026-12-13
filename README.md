# SehatYuk Mobile (Flutter)

Aplikasi Mobile Flutter untuk **SehatYuk** yang terintegrasi dengan Backend **Laravel REST API + Sanctum** dan database **Supabase PostgreSQL**.

## Konfigurasi Lingkungan (`.env`)

1. Salin `.env.example` menjadi `.env`:
   ```bash
   cp .env.example .env
   ```
2. Atur `API_BASE_URL` sesuai lingkungan:
   - **HP Fisik via kabel USB (disarankan saat development):**
     Jalankan backend Laravel di laptop (`php artisan serve`), lalu jalankan:
     ```bash
     adb reverse tcp:8000 tcp:8000
     ```
     Isi `.env`:
     ```env
     API_BASE_URL=http://127.0.0.1:8000/api/v1
     ```
   - **Android Emulator:** `http://10.0.2.2:8000/api/v1`
   - **Production / Hosting:** `https://domain-anda.com/api/v1`

## Menjalankan & Validasi

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter run
```
