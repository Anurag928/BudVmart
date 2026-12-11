# BudvMart (Flutter)

One Android app, four roles: **Customer · Owner · Staff · Delivery partner**.
Built from the Stitch project, restyled with a fresh-market look, gradients and motion.

## First run

```powershell
cd D:\BudVMart\app
flutter create . --project-name budvmart --org com.budvmart --platforms android
flutter pub get
flutter run
```

It runs in **demo mode** out of the box (data stored on the device), so every screen and the full order workflow can be tested before any keys exist.

Demo logins (shown on the sign-in screen too):

| Role | Login |
|---|---|
| Customer | any 10-digit number, OTP `123456` |
| Owner | `owner@budvmart.in` / `owner123` |
| Staff | `BM-STF-04` / `4444` (or `BM-STF-01` / `1111`) |
| Delivery | `9845011223` / `1234` |

## Order workflow

Customer places order → **Placed** → Owner/Staff **Confirm** → **Packed** → **Assign delivery partner** →
Partner **Picked up** (Out for delivery) → Partner **Delivered**. Stock is deducted on order and returned on cancel.
Every step notifies the customer (and staff / partner where relevant).

## Plugging in your keys

### Razorpay
```powershell
flutter run --dart-define=RAZORPAY_KEY=rzp_test_xxxxxxxx
```
The app needs only the **Key ID**. Never put the Key Secret in the app.
For production, create orders and verify payment signatures on a server (e.g. a Firebase Cloud Function).

### Cloudinary (product photos)
In Cloudinary: Settings → Upload → Add upload preset → Signing mode **Unsigned**.
```powershell
flutter run --dart-define=CLOUDINARY_CLOUD=your_cloud_name --dart-define=CLOUDINARY_PRESET=your_preset
```

### Firebase (auth + live database)
1. Create a Firebase project, add an Android app with package `com.budvmart.budvmart`.
2. Download `google-services.json` into `android/app/`.
3. In `android/settings.gradle(.kts)` and `android/app/build.gradle(.kts)` add the Google services plugin
   (or run `dart pub global activate flutterfire_cli` then `flutterfire configure`).
4. Enable **Authentication** → Phone, and Email/Password (create the owner user).
5. Create **Firestore**. Collections used: `products, categories, banners, staff, partners, orders, notices, settings`.

Once `google-services.json` is present the app switches from demo mode to Firebase automatically.

> Starter Firestore rules are for **testing only**. Lock them down before launch.

## Releasing to the Play Store
```powershell
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
flutter build appbundle --release --dart-define=RAZORPAY_KEY=rzp_live_xxx ...
```
Upload `build/app/outputs/bundle/release/app-release.aab` in Play Console.
