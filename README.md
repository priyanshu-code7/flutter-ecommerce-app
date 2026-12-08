# ShopPro — Advanced Mobile E-Commerce Prototype

A feature-rich Flutter e-commerce prototype built for **Module 05: Advanced Mobile Development**. This application demonstrates reactive state management, native device hardware integrations, runtime permission handling, global error catching, and multi-environment build configurations.

---

## Screenshots

<!-- Drag and drop your app screenshot image directly below this line in the GitHub editor -->
![ShopPro App Preview](screenshots/app_pre<img width="1243" height="708" alt="image_47aa248a" src="https://github.com/user-attachments/assets/8c7600c4-b779-4293-b0f4-c86b00cded3c" />
view.png)

*Left: Product Catalog & Cart Badge | Center: Checkout with GPS, Gallery & Notification | Right: Live Camera Scanner Overlay*

---

## Key Features & Module Objectives

### 1. State Management, Notifications & Permissions
* **Riverpod State Management:** Uses `StateNotifierProvider` (`CartNotifier`) to reactively manage cart items, item counts, and dynamic checkout totals across screens.
* **Local Push Notifications:** Integrates `flutter_local_notifications` to trigger instant order confirmation alerts upon checkout.
* **Runtime Permissions:** Gracefully requests and handles `Camera`, `Location`, and `Notification` permissions at runtime using `permission_handler`.

### 2. Device Hardware APIs
* **GPS Location Coordinates:** Uses `geolocator` on the Checkout screen to fetch live latitude and longitude coordinates for delivery verification.
* **Live Camera with Custom Overlay:** Implements `camera` inside a `Stack` layout with a custom 250×250 scanner frame overlay for visual product/barcode search.
* **Device Gallery Integration:** Uses `image_picker` to let users attach photos from their device gallery to an order.

### 3. Error Catching, Profiling & Build Configurations
* **Global Error Boundary:** Wraps the app initialization in `runZonedGuarded` alongside `FlutterError.onError` and `PlatformDispatcher.instance.onError` to catch UI and asynchronous exceptions without crashing.
* **Environment Build Configs:** Supports `DEV` and `PROD` modes via `--dart-define=ENV=prod`, automatically toggling debug banners and environment labels.
* **Performance Profiling:** Tested using Flutter DevTools in `--profile` mode to ensure smooth 60/120 FPS grid scrolling and proper camera controller disposal.

---

## Tech Stack & Packages

* **Framework:** Flutter (Material 3)
* **State Management:** `flutter_riverpod`
* **Hardware APIs:** `camera`, `geolocator`, `image_picker`
* **System & Alerts:** `permission_handler`, `flutter_local_notifications`

---

## Getting Started

### Prerequisites
* Flutter SDK installed (`>=3.0.0`)
* A physical Android or iOS device (recommended for testing live camera and GPS hardware)

### Installation
1. **Clone the repository:**
   ```bash
   git clone https://github.com
   cd flutter-ecommerce-app
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run in Development mode:**
   ```bash
   flutter run --dart-define=ENV=DEV
   ```

4. **Build Production Release APK:**
   ```bash
   flutter build apk --release --dart-define=ENV=PROD
   ```

---

## Required Native Permissions

To run hardware features on a real device, ensure the following permissions are declared:

* **Android (`android/app/src/main/AndroidManifest.xml`):**
  * `android.permission.CAMERA`
  * `android.permission.ACCESS_FINE_LOCATION`
  * `android.permission.POST_NOTIFICATIONS`
* **iOS (`ios/Runner/Info.plist`):**
  * `NSCameraUsageDescription`
  * `NSLocationWhenInUseUsageDescription`
  * `NSPhotoLibraryUsageDescription`

---

## Project Structure

```text
├── lib/
│   └── main.dart        # App entry, Riverpod cart state, Catalog, Checkout & Camera screens
├── pubspec.yaml         # Project dependencies and Flutter configuration
└── README.md            # Project documentation
```
