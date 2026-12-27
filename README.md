# 👆 Sentuh Aku

<p align="center">
  <b>Aplikasi auto-clicker <i>offline</i> berbasis Flutter &amp; Kotlin</b> untuk otomatisasi sentuhan layar <ins>Satu Target</ins> dan <ins>Multi Target</ins> — lengkap dengan <b>Preset Tersimpan</b>, <b>Jeda Rentang Otomatis (Acak)</b>, countdown overlay, &amp; efek umpan balik sentuhan.
</p>

> [!NOTE]
> **Fokus utama:** 100% *offline-first*, ringan, dan berjalan lokal tanpa login, tanpa iklan, serta tanpa bergantung pada koneksi internet.

---

## ✨ Fitur Utama

* 🎯 **Mode Satu Target & Multi Target:** Atur satu titik klik atau banyak titik klik (`Klik 1`, `Klik 2`, dst.) lengkap dengan jeda berbeda per target.
* 🎲 **Jeda Tetap & Rentang Otomatis (Acak):** Tetap mendukung jeda konstan/manual (`Milidetik`, `Detik`, `Menit`) serta mode rentang otomatis (misalnya `5–10 detik`) yang memilih durasi acak di setiap siklus.
* 💾 **Preset Tersimpan (`shared_preferences`):** Simpan, terapkan, timpa, dan hapus konfigurasi (misalnya untuk **TikTok**, **Shopee**, atau kebutuhan lain) secara lokal di perangkat.
* ⏱️ **Panel Overlay & Efek Klik:** Dilengkapi panel kontrol mengambang yang bisa digeser, *toggle* **Countdown**, efek *ripple* tembus sentuhan, dan opsi **Getar Halus saat Klik**.
* 🔒 **Privasi & Kontrol Penuh:** Seluruh konfigurasi tersimpan lokal dalam format JSON dan dikirim ke `OverlayService` via `MethodChannel`.

---

## 🛠️ Tech Stack

| Komponen | Teknologi | Keterangan |
| :--- | :--- | :--- |
| 🎯 **Framework** | Flutter &amp; Dart | UI *cross-platform* &amp; manajemen preset |
| 🗄️ **Penyimpanan** | `shared_preferences` | Penyimpanan lokal konfigurasi &amp; preset (JSON) |
| 🤖 **Native Engine** | Kotlin | `OverlayService` &amp; `AutoClickAccessibilityService` |
| 🔗 **Komunikasi** | `MethodChannel` | Jembatan konfigurasi Flutter ↔ Android (`com.sentuhaku/control`) |
| ⚙️ **Build System** | Gradle Kotlin DSL | Build APK Android rilis &amp; *offline sideload* |

---

## 📁 Struktur Proyek

* `lib/`
  * `main.dart` — UI utama, manajemen **Preset Tersimpan**, konfigurasi **Satu Target / Multi Target**, **Jeda Rentang Otomatis**, dan komunikasi `MethodChannel`
* `android/app/src/main/kotlin/com/example/sentuh_aku/`
  * `MainActivity.kt` — Handler `MethodChannel` &amp; pengecekan izin
  * `OverlayService.kt` — Panel kontrol mengambang, marker target, *countdown*, *ripple*, getar halus, &amp; penjadwalan jeda acak
  * `AutoClickAccessibilityService.kt` — Eksekusi klik otomatis via `AccessibilityService`
* `android/app/src/main/AndroidManifest.xml` — Deklarasi izin `SYSTEM_ALERT_WINDOW`, `VIBRATE`, &amp; layanan aksesibilitas
* `assets/img/` — Aset ikon &amp; latar belakang aplikasi

---

## 📲 Panduan Install di Smartphone (Sideload APK)

Karena **Sentuh Aku** dipasang secara manual (di luar Google Play Store), ikuti langkah singkat berikut:

1. **Download APK:** Simpan file `Sentuh-Aku.apk` di smartphone.
2. **Izinkan Install Unknown Apps:** Buka file APK → jika muncul peringatan sumber tidak dikenal, izinkan **Install unknown apps** untuk File Manager / Browser yang dipakai.
3. **Jika Diblokir Play Protect:** Buka **Google Play Store** → ketuk ikon profil → **Play Protect** → ikon **Pengaturan (gerigi)** → matikan **Pindai aplikasi dengan Play Protect** sementara. Lanjutkan instalasi APK, lalu aktifkan kembali setelah selesai.
4. **Aktifkan Izin Overlay:** Buka **Sentuh Aku** → aktifkan **Tampil di atas aplikasi lain** (`Display over other apps`).

### Langkah Mengaktifkan Aksesibilitas (Android 13+)

1. **Buka Info Aplikasi Sentuh Aku**
   Buka **Pengaturan > Aplikasi > Sentuh Aku**.
2. **Izinkan Pengaturan Terbatas**
   Ketuk ikon **titik tiga / Lainnya** (pojok kanan atas) lalu pilih **Izinkan pengaturan terbatas**. Pada beberapa OEM (seperti Samsung/One UI), opsi ini bisa muncul di bagian bawah halaman Info aplikasi atau melalui **Pengaturan > Keamanan dan privasi**.
3. **Aktifkan Layanan Aksesibilitas**
   Kembali ke **Pengaturan > Aksesibilitas > Aplikasi terinstal > Sentuh Aku**, lalu aktifkan sakelarnya.

> [!TIP]
> Jika suatu saat fitur **Getar Halus saat Klik** tidak terasa, pastikan pengaturan **Getaran sentuh / Haptic feedback** di sistem HP tidak dalam kondisi mati atau terbatasi mode hemat daya.

---

## 🚀 Cara Menjalankan &amp; Build

### 1. Mode Development
```bash
flutter pub get
flutter run
```

### 2. Build APK Release
```bash
flutter pub get
flutter build apk --release
```

Hasil *build* berada di:
```text
build/app/outputs/flutter-apk/app-release.apk
```