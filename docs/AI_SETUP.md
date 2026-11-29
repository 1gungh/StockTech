# Mengaktifkan Groq AI

Groq hanya dipanggil dari backend FastAPI. Jangan masukkan API key ke Flutter, `--dart-define`, Git, atau chat.

1. Buat atau ambil API key dari [Groq Console](https://console.groq.com/keys).
2. Buka `backend/.env` secara lokal. Jika belum ada, salin `backend/.env.example` sebagai `backend/.env`.
3. Isi variabel berikut pada file lokal tersebut:

   ```dotenv
   GROQ_API_KEY=gsk_...
   GROQ_MODEL=llama-3.3-70b-versatile
   ```

4. Restart FastAPI agar konfigurasi dibaca ulang.
5. Periksa kesiapan tanpa menampilkan credential:

   ```powershell
   Invoke-RestMethod http://127.0.0.1:8000/api/v1/ai/status
   ```

   Respons yang diharapkan mencantumkan `"groq_configured": true`, nama model, dan `"market_data_provider": "yfinance"`. Endpoint ini tidak pernah mengembalikan key.

6. Di aplikasi, buka tab **AI**. Status Groq akan terlihat pada header. Tanpa key, AI tetap menyediakan kalkulasi kuantitatif jika data tersedia, namun tidak mengarang narasi AI.

Groq dapat mengubah daftar model, harga, dan kuota. Periksa model yang masih aktif di [Groq model documentation](https://console.groq.com/docs/models). Gunakan model yang diizinkan untuk akunmu. Jangan menganggap kuota gratis atau ketersediaan model permanen.

## Data harga

YFinance/Yahoo Finance digunakan tanpa biaya provider melalui backend. Integrasi ini tidak resmi, tidak menjanjikan real-time, dapat dibatasi atau berubah, dan tidak dijamin mencakup setiap listing BEI. StockTech menampilkan sumber, tanggal bar terakhir, dan status cache bila tersedia. Untuk distribusi publik/komersial atau kutipan real-time yang andal, gunakan provider berlisensi IDX.
