<p align="center">
  <img src="docs/logo.png" alt="Logo PT Laksana Teknik" width="130">
</p>

<h1 align="center">Laksana Teknik — Aplikasi Pembuat Dokumen</h1>

Aplikasi Android (Flutter) untuk membuat **Invoice**, **Penawaran (Quotation)**,
dan **Surat Jalan** dengan kop surat, logo, tanda tangan & stempel, lalu
export ke **PDF** (cetak / bagikan) — sepenuhnya offline.

Di-branding untuk **PT Laksana Teknik** — NIB 2709230046374.

---

## Fitur

- 3 jenis dokumen: **Invoice**, **Penawaran**, **Surat Jalan**
- **PDF dibuat native di aplikasi** (paket `pdf`, tanpa WebView Android) —
  hasil langsung tampil di viewer dalam aplikasi dengan tombol cetak & bagikan
- **2 gaya Invoice**: *Minimalis (bersih)* — tampilan profesional & lapang,
  warna tema dipakai sebagai aksen halus — dan *Klasik (berwarna)*; bisa
  dipilih di Pengaturan
- Kop surat + **logo** (posisi kiri/tengah/kanan, bisa diganti dari galeri
  lewat Pengaturan, bisa reset ke logo bawaan)
- **Tema warna** dokumen dapat diubah (dipakai halus, tidak mencolok)
- Daftar barang: qty, satuan, harga, diskon per baris + deskripsi
- **Diskon global, PPN, DP, Pelunasan, Sisa Pembayaran, Grand Total**
- **Terbilang** otomatis (Bahasa Indonesia)
- Info bank & Syarat/Ketentuan
- **Tanda tangan & stempel** — geser langsung di preview untuk mengatur
  posisi, ukuran, rotasi, dan transparansi
- **Rekap Mutasi** — ringkasan jumlah dokumen & total nilai **per bulan /
  per tahun**, dengan filter jenis dokumen, terisi otomatis dari riwayat
- Riwayat dokumen tersimpan di perangkat (offline)
- Nomor dokumen otomatis (`INV/2026/001`, `QT/2026/001`, `SJ/2026/001`)

## Contoh Hasil PDF

| Invoice | Penawaran | Surat Jalan |
|---|---|---|
| ![Invoice](docs/screenshots/contoh_invoice.png) | ![Penawaran](docs/screenshots/contoh_quote.png) | ![Surat Jalan](docs/screenshots/contoh_delivery.png) |

---

## Prasyarat

1. **Flutter SDK** (stable, ≥ 3.16) — https://docs.flutter.dev/get-started/install/windows
2. **Android Studio** + Android SDK (untuk toolchain build APK)
3. Jalankan `flutter doctor` sampai bagian Android ✓

---

## Build APK (langkah cepat)

Buka terminal di folder proyek ini (`laksana_teknik`), lalu:

```bash
flutter pub get
flutter build apk --release
```

APK hasilnya ada di:

```
build/app/outputs/flutter-apk/app-release.apk
```

Salin file itu ke HP Android dan install (aktifkan "Install from unknown
sources" bila diminta).

> Untuk menjalankan langsung ke HP yang tercolok USB (mode debug):
> ```bash
> flutter run
> ```

### Helper otomatis (Windows PowerShell)

```powershell
./build_apk.ps1
```

Skrip ini menjalankan `flutter pub get` lalu `flutter build apk --release`
dan menunjukkan lokasi APK.

---

## Kalau build gagal karena versi Gradle/Flutter

Proyek ini sudah menyertakan scaffolding Android lengkap (Gradle 8.3, AGP 8.1).
Jika terjadi ketidakcocokan dengan versi Flutter Anda, regenerasi folder
platform (aman — `lib/`, `pubspec.yaml`, dan `assets/` tidak akan tertimpa):

```bash
flutter create --org com.laksanateknik --project-name laksana_teknik --platforms=android .
flutter pub get
flutter build apk --release
```

Setelah itu, kembalikan branding bila perlu:
- **Nama aplikasi**: `android/app/src/main/AndroidManifest.xml` →
  `android:label="Laksana Teknik"`
- **Ikon aplikasi**: file ikon ada di `android/app/src/main/res/mipmap-*`
  (sudah dibuat dari logo). Bila `flutter create` menimpanya, salin ulang
  atau jalankan paket `flutter_launcher_icons` dengan sumber
  `assets/images/logo.png`.

---

## Versi Web (Netlify)

Selain APK Android, aplikasi ini bisa dijalankan di **browser** dan di-hosting
di Netlify — rekan cukup buka link, tanpa install.

Build web:

```bash
flutter build web --release
# hasil static site: build/web/
```

Deploy ke Netlify (pilih salah satu):

- **Drag & drop**: buka https://app.netlify.com → seret folder `build/web`.
- **CLI**: `netlify deploy --prod --dir=build/web`
- **Continuous deploy dari GitHub**: hubungkan repo ini di Netlify. Konfigurasi
  build sudah ada di [`netlify.toml`](netlify.toml) (mengunduh Flutter lalu
  `flutter build web`, publish `build/web`, dengan SPA redirect).

> Catatan: pengaturan **posisi tanda tangan/stempel dengan geser** hanya di
> aplikasi Android. Di web, preview langsung menampilkan PDF final (tetap bisa
> cetak & unduh); tanda tangan/stempel memakai posisi default.

## Ubah data perusahaan

Semua identitas diisi lewat menu **Pengaturan** di aplikasi (ikon gerigi di
kanan atas): nama, alamat, email, telepon, bank, penanda tangan, tanda tangan,
stempel, tema warna, dan Syarat & Ketentuan default. Data disimpan di
perangkat.

Nilai default awal ada di `lib/models/company_profile.dart`.

---

## Struktur kode

```
lib/
  main.dart                     # entry point + tema
  theme/app_theme.dart          # warna & style brand hijau
  models/
    company_profile.dart        # profil perusahaan (persisten)
    document.dart               # DocType, Item, DocumentData, perhitungan total
  services/
    storage_service.dart        # simpan/muat (shared_preferences)
    formatters.dart             # format Rupiah & tanggal Indonesia
    terbilang.dart              # angka -> kata (Bahasa Indonesia)
    template_service.dart       # isi template HTML (Mustache) utk preview interaktif
    pdf_builder.dart            # pembuat PDF native (layout meniru template HTML)
    pdf_service.dart            # bangun PDF + cetak & bagikan
  screens/
    home_screen.dart            # dashboard + riwayat
    settings_screen.dart        # pengaturan perusahaan (logo, bank, ttd, tema)
    document_editor_screen.dart # form dokumen
    preview_screen.dart         # preview interaktif + export
    pdf_view_screen.dart        # viewer PDF dalam aplikasi (cetak/bagikan)
    report_screen.dart          # Rekap Mutasi per bulan / per tahun
  widgets/
    item_editor_sheet.dart      # tambah/ubah barang
assets/
  images/logo.png               # logo Laksana Teknik
  templates/{invoice,quote,delivery}.html
  js/interact.min.js            # drag tanda tangan/stempel (offline)
```

---

## Catatan

- **Preview vs PDF**: preview dokumen memakai WebView + template HTML
  (`assets/templates/*.html`) agar tanda tangan/stempel bisa digeser
  interaktif. Export PDF **tidak** memakai WebView — dibangun ulang native di
  `lib/services/pdf_builder.dart` (konversi CSS px → pt = ×0,75). Jika
  mengubah desain template HTML, sesuaikan juga `pdf_builder.dart`.
- Aplikasi bekerja **offline**; koneksi internet tidak diperlukan.
- Package name: `com.laksanateknik.app`.
- Build `--release` di atas memakai signing debug agar APK langsung bisa
  di-install. Untuk rilis ke Google Play, buat keystore produksi dan atur
  `signingConfigs` di `android/app/build.gradle`.
