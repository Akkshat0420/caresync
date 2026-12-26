# CareSync Staff

Flutter companion application for clinic staff (**DOCTOR**, **LAB_TECH**, and **PHARMACIST**).
`ADMIN` and `RECEPTIONIST` workflows remain on the CareSync Next.js web panel.
https://clinicmanagement-lyart.vercel.app/
Admin
email:admin@clinic.in
password:admin@clinic.in

| Role | Email | Password |
|---|---|---|
| Doctor | asdfg@gmail.com | Akku@2004 |
| Pharmacist | shivampharma@gmail.com | Akku@2004 |
| Laboratory | surendralab@gmail.com | Akku@2004 |


## Requirements

- Flutter stable SDK (`>= 3.9.0` Dart SDK)
- Backend Clinic Management API v1.0.0 (`/api/v1`)

## Running in Development

```bash
flutter pub get
flutter run --dart-define=BACKEND_API_URL=https://clinic-1-frdg.onrender.com
```

## Verification & Tests

```bash
flutter analyze --no-pub
flutter test --no-pub
```

## Android Release Signing & Build

Release builds enforce an `https://` `BACKEND_API_URL` at startup (`AppConfig.assertValidReleaseConfig`) and disable Android cleartext traffic (`android:usesCleartextTraffic="false"`) and device backups (`android:allowBackup="false"`).

1. Create a release keystore locally (outside version control) and copy `android/key.properties.example` to `android/key.properties` with your keystore path and passwords.
2. Build a signed release APK or App Bundle:

```bash
flutter build apk --release --dart-define=BACKEND_API_URL=https://clinic-1-frdg.onrender.com
flutter build appbundle --release --dart-define=BACKEND_API_URL=https://clinic-1-frdg.onrender.com
```

## Security Practices

- JWT access and refresh tokens are stored exclusively via `FlutterSecureStorage` (Android `EncryptedSharedPreferences` / iOS Keychain `first_unlock_this_device`).
- `ApiClient` and `AuthInterceptor` reject cross-origin URLs and never attach `Authorization` headers to third-party origins.
- Clinical PDF documents are fetched in memory via Bearer-authenticated `ApiClient.getBytes` and verified for `%PDF-` magic bytes before rendering.
- No secrets, keystores, or Firebase config files are committed to Git.
