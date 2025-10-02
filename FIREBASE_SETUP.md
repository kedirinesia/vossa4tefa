# Setup Firebase untuk Version Validation dengan Download URL

## Struktur Database Firestore

Untuk fitur validasi versi dengan download URL, Anda perlu membuat dokumen di Firestore dengan struktur berikut:

### Collection: `validate_version`
### Document ID: `versionName`

```json
{
  "minimum": "4.0.0",
  "downloadUrl": "https://github.com/your-repo/releases/latest"
}
```

### Penjelasan Field:

1. **minimum** (String): Versi minimum yang diperlukan aplikasi
   - Format: "major.minor.patch" (contoh: "3.0.0", "4.1.2")
   - Aplikasi akan membandingkan versi saat ini dengan nilai ini

2. **downloadUrl** (String): URL untuk download versi terbaru (camelCase)
   - Bisa berupa link ke:
     - Google Play Store: `https://play.google.com/store/apps/details?id=com.yourapp.id`
     - App Store: `https://apps.apple.com/app/your-app/id123456789`
     - GitHub Releases: `https://github.com/username/repo/releases/latest`
     - Website download: `https://yourwebsite.com/download`

## Cara Setup di Firebase Console:

1. Buka Firebase Console (https://console.firebase.google.com)
2. Pilih project Anda
3. Klik "Firestore Database"
4. Klik "Start collection"
5. Collection ID: `validate_version`
6. Document ID: `versionName`
7. Tambahkan fields:
   - Field: `minimum`, Type: string, Value: `4.0.0`
   - Field: `downloadUrl`, Type: string, Value: `https://your-download-link.com`

## Testing:

Untuk menguji fitur ini:
1. Set versi minimum di Firebase lebih tinggi dari versi aplikasi saat ini
2. Pastikan download_url terisi dengan URL yang valid
3. Jalankan aplikasi
4. Aplikasi akan menampilkan error screen dengan tombol "Download Versi Terbaru"

## Contoh Versi Aplikasi Saat Ini:
Versi aplikasi saat ini: `3.0.0+1` (dari pubspec.yaml)

Jika Anda set minimum version di Firebase menjadi `4.0.0`, maka tombol download akan muncul.
