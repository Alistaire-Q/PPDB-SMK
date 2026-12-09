# PPDB SMK Nusantara 1

Aplikasi Penerimaan Peserta Didik Baru (PPDB) untuk calon siswa dan operator
sekolah. Antarmuka memakai bahasa visual "Kartu & Tinta": kop surat, kartu
peserta, lembar disposisi, surat keterangan, dan meja operator.

- Flutter + Riverpod + go_router
- Supabase untuk autentikasi dan data produksi
- Tema: Lora (judul) dan Poppins (isi), keduanya dibundel lokal
- PDF: `pdf` + `printing`, dengan `pdf.js` lokal di `web/pdfjs/`

## Menjalankan

```powershell
flutter pub get
flutter run -d chrome
```

## Akun lokal (tanpa backend)

Halaman **Buat Akun Baru** tidak memanggil Supabase. Akun disimpan di
perangkat (`SharedPreferences`), lalu setelah menekan **Daftar** pengguna
langsung masuk ke Beranda seolah sudah terdaftar.

- kata sandi disimpan sebagai hash, bukan teks biasa;
- akun yang sama dapat dipakai untuk **Masuk** kembali;
- sesi dan formulir yang sudah diisi dipulihkan saat halaman dimuat ulang;
- tidak ada request jaringan pada alur daftar dan masuk akun lokal.

Tombol **Pratinjau Meja Operator** tetap tersedia di halaman masuk untuk
melihat area operator dengan data contoh. Data contoh diambil dari
`lib/core/services/demo_data.dart` dan hanya tersimpan di memori.

### Simulasi lembar disposisi

Pada mode lokal/simulasi, halaman **Status** menampilkan banner simulasi. Tahap
perjalanan pendaftaran maju otomatis setiap **30 detik** (Dikirim →
Verifikasi → Seleksi → Pengumuman → Daftar ulang) agar tahap berikutnya
dapat diuji tanpa menunggu operator. Tombol **Lanjut** mempercepat satu
tahap. Riwayat tahapan disimpan bersama pendaftar di `SharedPreferences`
sehingga tetap konsisten setelah halaman dimuat ulang.

### Perubahan formulir

- Formulir A.4 hanya meminta satu pilihan jurusan dan dua jalur prestasi
  (akademik/non-akademik).
- Formulir A.5 tidak lagi meminta KTP orang tua; SKHUN diganti **TKA**.
  Dokumen lama tetap dapat dibaca, tetapi tidak ditampilkan lagi.

## Build web offline

CanvasKit dan pdf.js harus diambil dari berkas lokal, bukan CDN:

```powershell
flutter build web --release --no-web-resources-cdn
python -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Buka `http://127.0.0.1:8080`. Roboto juga dibundel di `assets/fonts/` agar
CanvasKit tidak mengunduh font fallback dari `fonts.gstatic.com`.

Untuk menguji benar-benar offline, buka DevTools > Network > Offline, atau
blokir seluruh request `https://*`; aplikasi tetap dapat dipakai sampai
pratinjau PDF.

## Build APK Android

Prasyarat: Android SDK (platform 36, build-tools 36.0.0) dan JDK 17+.
Arahkan `JAVA_HOME` ke JDK tersebut, lalu jalankan:

```powershell
flutter build apk --release
```

Hasil build: `build/app/outputs/flutter-apk/app-release.apk`. APK ini
ditandatangani dengan kunci debug sehingga bisa langsung dipasang untuk
pengujian (aktifkan "Instal dari sumber tidak dikenal" di perangkat). Untuk
distribusi resmi, ganti `signingConfig` di `android/app/build.gradle.kts`
dengan keystore rilis.

## Pengujian

```powershell
flutter analyze --no-fatal-infos lib
flutter test
```

## Konfigurasi Supabase

Nilai bawaan ada di `lib/core/constants/app_constants.dart` dan dapat
ditimpa saat build:

```powershell
flutter build web --release --no-web-resources-cdn `
  --dart-define=SUPABASE_URL=https://<project>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<publishable-key>
```

Skema database dan Edge Function ada di folder `supabase/`. Jangan pernah
menaruh `service_role` key di aplikasi.
