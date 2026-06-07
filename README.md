# TrackMe Flutter App

Personal & Small Business Tracking App for Android (Flutter).

## Features

- **Vehicles** — Track documents (insurance, revenue license), service history, expiry alerts
- **Billing** — Create and manage invoices, mark payments, PDF download
- **Agriculture** — Record harvests (coconut, cinnamon, tea, etc.), expenses, profit tracking
- **Workers** — Manage laborers, attendance, salary payments, balance tracking
- **Reminders** — Push notifications for expiring documents and payments
- **Analytics** — Monthly revenue, harvest charts, vehicle cost breakdown
- **Offline-First** — All data cached locally with Hive; syncs when back online

## Project Structure

```
lib/
├── main.dart                    # Entry point
├── core/
│   ├── constants/               # App-wide constants
│   ├── network/                 # Dio client, connectivity
│   ├── router/                  # GoRouter navigation
│   ├── services/                # Notifications, offline sync
│   ├── theme/                   # AppColors, AppTheme, AppTextStyles
│   └── utils/                   # Formatters
├── features/
│   ├── auth/                    # Login, register, Firebase auth
│   ├── home/                    # Dashboard with stats and alerts
│   ├── vehicles/                # Vehicle list, detail, add, documents, services
│   ├── billing/                 # Bill list, create, detail, PDF
│   ├── agriculture/             # Harvest records and stats
│   ├── workers/                 # Worker list, detail, payments
│   ├── reminders/               # Reminder list and notifications
│   └── analytics/               # Charts and annual overview
└── shared/widgets/              # Reusable UI components
```

## Setup

### Prerequisites
- Flutter SDK 3.16+ (`flutter --version`)
- Android Studio / VS Code with Flutter extension
- A running TrackMe backend (see `trackme-backend/`)

### 1. Get dependencies
```bash
flutter pub get
```

### 2. Configure API URL
Edit `lib/core/constants/app_constants.dart`:
```dart
// Android emulator (default)
static const String baseUrl = 'http://10.0.2.2:5000/api';

// Physical device (replace with your machine's IP)
// static const String baseUrl = 'http://192.168.1.x:5000/api';

// Production
// static const String baseUrl = 'https://your-api.com/api';
```

### 3. Firebase Setup (for push notifications)
1. Create a Firebase project at https://console.firebase.google.com
2. Add Android app with package name `com.trackme.app`
3. Download `google-services.json` → place in `android/app/`
4. Enable Firebase Authentication and Cloud Messaging

> **Without Firebase:** The app works without Firebase — push notifications are disabled but all other features work.

### 4. Fonts
Download Poppins from Google Fonts and place in `assets/fonts/`:
- `Poppins-Regular.ttf`
- `Poppins-Medium.ttf`
- `Poppins-SemiBold.ttf`
- `Poppins-Bold.ttf`

Or run this script:
```bash
mkdir -p assets/fonts
cd assets/fonts
curl -L "https://fonts.google.com/download?family=Poppins" -o poppins.zip
unzip poppins.zip "Poppins-Regular.ttf" "Poppins-Medium.ttf" "Poppins-SemiBold.ttf" "Poppins-Bold.ttf"
rm poppins.zip
```

### 5. Run
```bash
# Start backend first
cd ../trackme-backend && make up

# Run Flutter app
flutter run
```

## Code Generation

The `.g.dart` files (Hive adapters) and `.freezed.dart` files are pre-generated and included. If you modify any model, regenerate:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

## Building for Release

```bash
# Generate a keystore (first time only)
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

# Build APK
flutter build apk --release

# Build App Bundle (for Play Store)
flutter build appbundle --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Architecture

- **State Management:** Riverpod (`AsyncNotifier`, `StateNotifierProvider`, `FutureProvider`)
- **Navigation:** GoRouter with ShellRoute (bottom nav)
- **Local Storage:** Hive (offline-first)
- **HTTP Client:** Dio with auth interceptor
- **Auth:** JWT + Firebase dual-mode
- **Charts:** fl_chart

## Troubleshooting

| Issue | Fix |
|-------|-----|
| API connection refused | Check `baseUrl` in `app_constants.dart`; ensure backend is running |
| Push notifications not working | Add `google-services.json` for Firebase |
| Fonts not loading | Add Poppins `.ttf` files to `assets/fonts/` |
| Hive error on startup | Clear app data and restart |
| Build error on `.g.dart` | Run `flutter pub run build_runner build` |
