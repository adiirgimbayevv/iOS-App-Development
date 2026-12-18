# Narxoz Sports Store & Photo Diary

Cross-platform Flutter mobile application built for the **Mobile Development (RMPFlutter 3301)** Final Project at Narxoz University.

## Screenshots

| Login & Roles | Catalog Feed | Product Details |
| :---: | :---: | :---: |
| <img src="screenshots/1_login.png" width="230" alt="Login Screen" /> | <img src="screenshots/2_catalog_feed.jpg" width="230" alt="Catalog Feed" /> | <img src="screenshots/3_product_detail.jpg" width="230" alt="Product Details" /> |

| Athlete Training (Supabase) | Notes & Settings Vault |
| :---: | :---: |
| <img src="screenshots/4_training_program.jpg" width="230" alt="My Training Program" /> | <img src="screenshots/5_notes_vault.png" width="230" alt="Notes & Settings Vault" /> |

## Key Features

- **Authentication (`AuthCubit` + `BlocConsumer` + Supabase)**: Role-based login & registration (`Guest`, `Athlete`, `Trainer`) backed by Supabase PostgreSQL (`app_users`) with offline fallback and 1-tap demo credentials (`guest@narxoz.kz`, `athlete@narxoz.kz`, `trainer@narxoz.kz` / `123456`).
- **Role-Based Dashboards (Supabase PostgreSQL)**:
  - **Guest**: Default Sport Nutrition Store (`Feed`, `Favorites`, `Vault`, `Profile`).
  - **Athlete**: Extra **`Training`** tab (*My Training Program*) synced live with Supabase `training_programs` (add, toggle completed, delete).
  - **Trainer**: Extra **`Students`** tab (*My Students*) synced live with Supabase `student_results` (add athlete, update results & progress slider, delete).
  - **Photo Diary (GPS Journal)**: Accessible cleanly from `Profile` for all roles.
- **Live Cloud REST API (`Sport Nutrition JSON API`)**: Async `http.get` requests to the hosted cloud JSON endpoint (`https://raw.githubusercontent.com/adiirgimbayevv/iOS-App-Development/main/api/products.json`) with 10-second timeout, type-safe `Product.fromJson`, and 3 UI states (`Loading` -> `Success Feed` -> `Error with Retry`), plus Pull-to-Refresh and List/Grid toggle.
- **Product Details & Gallery**: Smooth `Hero` image transitions, swipeable `PageView.builder` photo carousel with animated dot indicators and page counter, and shareable deep link modal.
- **Event-Driven Cart (`CartBloc`)**: Centralized state management (`AddProductEvent`, `RemoveProductEvent`, `ClearCartEvent`, `LoadCartEvent`) with real-time AppBar badge sync across all screens.
- **Offline Persistence (`SharedPreferences` + JSON)**: Pre-loaded Dark/Light theme before `runApp()` (no launch flicker), offline caching of cart items, favorites, notes vault, and geotagged photo diary entries that survive app force-quit & cold restart.
- **Multimedia & Hardware (`PhotoDiaryScreen`)**: Camera/Gallery capture via `image_picker` (compressed to 80% quality, max 1080px) + live browser webcam viewfinder on Web, real-time GPS coordinates & accuracy via `geolocator`, and native Android/iOS runtime permissions.

## Bonus Features

- **Encrypted Session Storage (`flutter_secure_storage`)**: Encrypts session data and auth tokens in iOS Keychain / Android KeyStore.
- **Deep Linking (`narxoz://store/product/{id}`)**: Native Android `AndroidManifest.xml` intent filter, iOS `Info.plist` URL scheme, `onGenerateRoute` handler, and in-app test dialog.
- **Real-Time Debounced Search**: 300 ms `Timer` debounce filter in `CatalogFeedScreen`.
- **Custom App Icon & Native Splash**: Configured via `flutter_native_splash` and `flutter_launcher_icons`.

## Project Structure

```text
api/
└── products.json
screenshots/
├── 1_login.png
├── 2_catalog_feed.jpg
├── 3_product_detail.jpg
├── 4_training_program.jpg
└── 5_notes_vault.png
lib/
├── main.dart
├── athlete/
│   └── training_program_screen.dart
├── auth/
│   ├── auth_cubit.dart
│   ├── auth_storage.dart
│   ├── login_screen.dart
│   └── registration_screen.dart
├── cart/
│   ├── cart_bloc.dart
│   ├── cart_provider.dart
│   └── cart_view_screen.dart
├── catalog/
│   ├── api_service.dart
│   ├── catalog_feed_screen.dart
│   ├── deep_link_handler.dart
│   └── detail_screen.dart
├── core/
│   ├── account_settings_screen.dart
│   ├── app_theme.dart
│   ├── main_shell.dart
│   ├── models.dart
│   ├── sample_data.dart
│   └── supabase_service.dart
├── diary/
│   ├── photo_diary_screen.dart
│   ├── web_camera_stub.dart
│   └── web_camera_web.dart
├── trainer/
│   └── students_screen.dart
├── vault/
│   └── notes_vault_screen.dart
└── labs/
    ├── lab4.dart
    └── lab5.dart
```

## Getting Started

```bash
flutter pub get
flutter run
```

To run static analysis and tests:

```bash
flutter analyze
flutter test
```
