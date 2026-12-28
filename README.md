# gtd_mobile_app

GTD Logistics Mobile Application (Flutter).

## Firebase & Push Notifications Setup (Android)

File `android/app/google-services.json` **tidak di-commit** ke Git (diabaikan melalui `.gitignore`).

Untuk menyiapkan konfigurasi Firebase secara lokal:
1. Buka Firebase Console proyek GTD (pastikan `project_id` sama dengan `FIREBASE_CREDENTIALS` di backend).
2. Buka **Project Settings → General → Your apps → Android app** dengan package name `id.co.gtdjaya.gtd`.
3. Unduh file **`google-services.json`** dan simpan di:
   `android/app/google-services.json`
4. Jalankan `flutter pub get` lalu `flutter build apk --debug` atau `flutter run`.
