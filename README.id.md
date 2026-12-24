# Djong Mobile Kit

Aplikasi starter Flutter multi-platform (Android, iOS, Web, Desktop) yang bersih dan ringan, ditenagai oleh [`djong_flutter`](https://pub.dev/packages/djong_flutter) (`^0.1.0`) serta murni menggunakan `package:flutter/widgets.dart`.

Terhubung langsung ke `djong-saas-kit` atau backend Djong lainnya melalui Zero-API RPC (`/__djong/rpc/<action>`) dan Server-Sent Events (`/__djong/live`), dilengkapi mode fallback offline-first otomatis saat server lokal tidak sedang berjalan.

[Read in English (README.md)](README.md)

## Fitur Utama

- **Tanpa Dependensi Pihak Ketiga Berlebih**: Hanya bergantung pada SDK `flutter` dan `djong_flutter: ^0.1.0`.
- **UI Murni `flutter/widgets.dart`**: Tidak menggunakan `material.dart` maupun `cupertino.dart` demi ukuran minimal dan kompatibilitas lintas versi Flutter 3.19 hingga 3.50+.
- **Arsitektur Sinyal Reaktif**: Menggunakan `DjongSignal`, `DjongComputed`, dan `DjongBuilder` untuk pembaruan UI terukur tanpa paket state management eksternal.
- **Autentikasi & TOTP 2FA Opsional**: Dibangun di atas `DjongAuth` dengan validasi email/kata sandi serta alur verifikasi TOTP 6 digit.
- **Pengalih & Pembuatan Workspace**: Beralih antar workspace atau buat workspace baru dengan antrean offline otomatis saat koneksi terputus.
- **Antrean Mutasi Offline FIFO**: Menggunakan `DjongOfflineQueue` lengkap dengan tombol enqueue dan flush.
- **Feed Aktivitas SSE Real-Time**: Terhubung ke `/__djong/live` melalui `DjongLiveStream` beserta indikator status koneksi.
- **Token Desain Terang & Gelap**: Pengalih tema `DjongPalette` reaktif melalui `DjongThemeController`.

## Struktur Proyek

```text
lib/
  main.dart                       # Titik masuk aplikasi
  src/
    app.dart                      # Root WidgetsApp untuk transisi AuthScreen / DashboardScreen
    state.dart                    # AppController yang mengintegrasikan DjongClient, DjongAuth, DjongLiveStream, DjongOfflineQueue
    theme.dart                    # Token warna DjongPalette terang/gelap dan DjongThemeController
    screens/
      auth_screen.dart            # Layar login dan verifikasi TOTP 2FA opsional
      dashboard_screen.dart       # Workspace, Antrean Offline, Feed Aktivitas, Pengalih Tema, Logout
    widgets/
      ui_kit.dart                 # Komponen tombol, input teks, kartu, dan badge murni widgets.dart
test/
  app_test.dart                   # Pengujian widget dan controller
```

## Mulai Cepat

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Untuk mengarahkan klien ke server `djong-saas-kit` yang aktif, tentukan `baseUrl` saat membuat `DjongMobileApp` di `lib/main.dart`:

```dart
runApp(const DjongMobileApp(baseUrl: 'https://api.example.com'));
```

Jika tidak ada backend yang aktif di `http://localhost:3000`, proses login otomatis mengaktifkan mode fallback offline-first sehingga seluruh alur (pengalihan workspace, enqueue/flush antrean offline, tantangan TOTP dengan email mengandung `+2fa`, pengalih tema, dan logout) dapat diuji secara lokal.

## Lisensi

Lisensi MIT. Lihat [LICENSE](LICENSE).
