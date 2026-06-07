# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
flutter pub get                                              # install dependencies
flutter run                                                 # run on connected device/emulator
flutter analyze                                             # lint
flutter test                                                # run tests
flutter test test/path/to/test.dart                         # run single test file
flutter build apk --release                                 # release APK
flutter build appbundle --release                           # Play Store bundle

# After modifying any model annotated with @HiveType, @freezed, or @JsonSerializable:
flutter pub run build_runner build --delete-conflicting-outputs
```

The `.g.dart` (Hive adapters, JSON) and `.freezed.dart` files are committed — only regenerate after modifying annotated models.

## Architecture

### Feature structure

Each feature follows this layout:
```
features/<name>/
  data/
    models/        # Hive + JSON models (@HiveType + @JsonSerializable or @freezed)
    repositories/  # Repository class + Riverpod Notifier (both in the same file)
  presentation/
    pages/         # ConsumerWidget / ConsumerStatefulWidget screens
    bloc/          # StateNotifier-based state (only auth uses this currently)
```

### Offline-first data flow

Repositories try the API first and fall back to the Hive box on failure. On a successful API response they overwrite the local cache. Writes go directly to the API (no local-first queue for most features). `SyncService` (`core/services/sync_service.dart`) provides a pending-operations queue via the `pendingSyncBox` Hive box, but individual feature repositories are responsible for using it.

### State management

- **Riverpod** throughout. The global `ProviderScope` wraps the app in `main.dart`.
- Feature lists use `AsyncNotifier` via `AsyncNotifierProvider` (e.g. `VehiclesNotifier`).
- Auth uses `StateNotifier<AuthState>` with a `@freezed` union (`AuthState`).
- Derived read-only values use `FutureProvider.family` (e.g. `vehicleDetailProvider`).

### Navigation

GoRouter with a `ShellRoute` that renders `MainShell` (bottom nav) for all authenticated screens. The `routerProvider` watches `authNotifierProvider` and redirects unauthenticated users to `/login` and authenticated users away from auth screens.

### Networking

`dioProvider` configures a `Dio` instance with `baseUrl` from `AppConstants.baseUrl`. An `_AuthInterceptor` reads the JWT from `SharedPreferences` (key `auth_token`) and attaches it as a `Bearer` header. `ApiFailure` wraps `DioException` into user-readable messages.

**To change the API target**, edit `lib/core/constants/app_constants.dart`:
- Android emulator: `http://10.0.2.2:5000/api` (default)
- iOS simulator: `http://localhost:5000/api`
- Physical device: `http://<machine-ip>:5000/api`

### Firebase

Firebase is optional. If `google-services.json` is absent, the `Firebase.initializeApp()` call in `main.dart` is silently swallowed and the app runs without push notifications. Package name: `com.trackme.app`.

### Hive type IDs

Type IDs are defined in `AppConstants` and must be unique across the whole app. The current range is 0–10. Assign the next integer when adding a new `@HiveType` model.

### Theme & fonts

`AppTheme.lightTheme` is in `core/theme/app_theme.dart`. The app uses **Poppins** (Regular/Medium/SemiBold/Bold) — `.ttf` files must be placed in `assets/fonts/` (not committed; see README for download script).
