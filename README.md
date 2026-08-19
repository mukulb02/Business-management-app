# Himachal Photo House — App

> Built for Himachal Photo House, but written so it's easy to reuse for any
> made-to-order / small-catalog business — see
> ["Reusing this for another business"](#reusing-this-for-another-business)
> below for the short list of places to swap in your own branding.

A Flutter app for selling photo frames, with a customer-facing shop and an
admin panel for managing products, raw-material inventory, and India Post
order tracking. Built with Firebase (Auth, Firestore, Cloud Messaging) plus
Cloudinary for product image hosting, so the exact same codebase builds for
Android, iOS, **and the web** — one project, three targets, no rewrite
needed. Image uploads use raw bytes (not `dart:io File`) specifically so
this works in a browser too.

**Why Cloudinary instead of Firebase Storage:** Firebase now requires the
paid Blaze plan just to *enable* Storage, even though usage itself is free
within a quota. Cloudinary's free tier (25GB storage/bandwidth) needs no
credit card and plugs in with a few lines of code — see "Image hosting
setup" below.

## What's included

**Customer side**
- Email/password and Google sign-in
- Product browsing with search & category filters
- Cart → checkout with address form and manual payment methods (UPI / COD /
  Bank Transfer) — no payment gateway required to launch
- Order history and a live order-tracking timeline, including the India
  Post tracking ID once the admin dispatches the order
- Profile screen, Contact Us (call/email/WhatsApp + in-app message form)

**Admin side** (any user with `isAdmin: true` on their Firestore profile)
- Dashboard: pending orders, today's orders, low-stock alerts, and
  dispatch-deadline reminders
- Product management: add/edit/hide products, upload photos, set price,
  discount price, stock count, and which raw materials each product
  consumes
- Raw-material inventory management: track quantity on hand, set a
  low-stock alert threshold, cost per unit, supplier
- Order management: change status, mark payment received, set an India
  Post tracking ID (auto-marks the order "Dispatched"), and set a dispatch
  deadline that triggers a reminder notification

**Automatic behaviour**
- Placing an order atomically deducts the finished product's stock *and*
  every raw material that product consumes — so your material counts stay
  accurate without any manual bookkeeping.
- A scheduled Cloud Function (`functions/index.js`) runs hourly and pushes
  a notification to the admin for any material at/below its low-stock
  threshold, and for any order whose dispatch deadline is within 24 hours
  and hasn't shipped yet.
- Customers get a push notification whenever their order status changes or
  a tracking ID is added.
- Admins get a push notification the moment a new order comes in.

## Project layout

```
lib/
  models/       Data classes (Product, InventoryItem, Order, AppUser, ...)
  services/     Firebase access (auth, firestore, storage, notifications)
  providers/    App state (Provider/ChangeNotifier)
  routes/       go_router setup with role-based redirects
  screens/
    auth/       Login, Signup
    user/       Shop, product detail, cart, checkout, orders, profile
    admin/      Dashboard, product/inventory/order management
  widgets/      Shared UI pieces
firestore.rules Security rules (users only see their own data; admin-only
                writes for products/inventory/order management)
firestore.indexes.json  Composite indexes the app's queries need (deploy
                this alongside the rules — see step 3 below — or Firestore
                will error with "the query requires an index" the first
                time you open Shop/Orders)
functions/      Cloud Functions for scheduled + event-driven notifications
```

## One-time setup

You'll need [Flutter](https://docs.flutter.dev/get-started/install) and a
free [Firebase](https://console.firebase.google.com) account.

### 1. Create the Flutter project shell

This folder ships with `pubspec.yaml`, `lib/`, `firestore.rules`, and
`functions/` — the pieces that don't come from `flutter create`. Generate
the platform folders (`android/`, `ios/`, etc.) around them:

```bash
flutter create --platforms=android,ios,web --org com.himachalphotohouse --project-name himachal_photo_house .
```

Run that *inside* this folder (it won't overwrite `lib/` or `pubspec.yaml`
if you answer "no" to overwrite prompts — or just let it regenerate
`android/`/`ios/` and keep your `lib/`).

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Create a Firebase project & connect the app

```bash
npm install -g firebase-tools     # if you don't have it
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

Follow the prompts to create/select a Firebase project and register
Android + iOS apps. This overwrites `lib/firebase_options.dart` with your
real project credentials.

In the Firebase console, enable:
- **Authentication** → Email/Password, and Google
- **Firestore Database** (start in production mode)
- **Cloud Messaging**

(No Firebase Storage needed — see "Image hosting setup" below for Cloudinary instead.)

Then deploy the security rules:

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

### 4. Image hosting setup (Cloudinary)

Product photos upload to Cloudinary rather than Firebase Storage:

1. Create a free account at [cloudinary.com](https://cloudinary.com) — no
   credit card required for the free tier.
2. On your dashboard home, note your **Cloud name** (shown near the top).
3. Go to **Settings → Upload → Upload presets → Add upload preset**. Set
   **Signing Mode** to **Unsigned** (this lets the app upload directly
   without a server), give it any name, and save.
4. Open `lib/utils/constants.dart` and set:
   ```dart
   static const cloudinaryCloudName = 'your-cloud-name';
   static const cloudinaryUploadPreset = 'your-preset-name';
   ```

That's it — no Cloudinary SDK needed, the app just does a plain HTTP
upload. Free tier covers 25GB storage/bandwidth, which is far more than a
product catalog like this will use.

### 5. Make your own account an admin

Sign up once inside the app (as a normal customer), then in the Firebase
console open **Firestore → users → your uid** and change `isAdmin` from
`false` to `true`. Reopen the app — you'll land on the admin dashboard.

### 6. (Optional) Deploy the reminder Cloud Functions

```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```

This powers the hourly low-stock / dispatch-deadline reminders and the
order-update push notifications. The app works fine without it — you'll
just rely on the in-app dashboard alerts instead of push notifications.

### 7. Run it

```bash
flutter run                 # picks a connected device/emulator
flutter run -d chrome       # run as a website in Chrome
flutter run -d android      # run on a connected Android device/emulator
```

Once you're happy with it, build real artifacts:

```bash
flutter build apk           # Android installable .apk
flutter build appbundle     # Android .aab for Play Store
flutter build web           # static website -> build/web/
```

`flutter build web` produces a plain static site (HTML/JS/CSS) you can host
anywhere — Firebase Hosting is the easiest match since you're already using
Firebase:

```bash
firebase init hosting       # point the public dir at build/web
firebase deploy --only hosting
```

### Web-specific setup (only if you want the website)

Two things need one extra step on web that Android/iOS don't require:

- **Google Sign-In on web** needs your OAuth web client ID added to
  `web/index.html` as a `<meta name="google-signin-client_id" content="...">`
  tag (or the newer `<script>` init, per the `google_sign_in` package docs).
  `flutterfire configure` usually does most of this for you when it detects
  a web app.
- **Push notifications on web** are optional and off by default here —
  `flutter_local_notifications` doesn't support browsers, and FCM on web
  needs a VAPID key plus a `web/firebase-messaging-sw.js` service worker.
  If you want web push, grab the VAPID key from Firebase console → Project
  Settings → Cloud Messaging → Web Push certificates, set it in
  `lib/services/notification_service.dart` (`_webVapidKey`), and add the
  service worker file (Firebase's docs have a short snippet for this). Skip
  it and the website still works fine — you'll just rely on the in-app
  dashboard for stock/order alerts on that platform instead of OS pushes.

## Preparing for app store submission

- **Android (Google Play):** update `android/app/build.gradle`
  (`applicationId`), add a real app icon, then `flutter build appbundle`.
- **iOS (Apple App Store):** open `ios/Runner.xcworkspace` in Xcode, set
  your Team/Bundle ID (match what you gave `flutterfire configure`), add
  push notification & sign-in-with-Apple capabilities if you want Apple's
  required alternative to Google Sign-In, then `flutter build ipa`.
- Apple requires **Sign in with Apple** as an option any time you offer a
  third-party sign-in like Google — budget time to add that button before
  submitting to the App Store.
- Fill in `AppConstants.supportPhone` / `supportEmail` in
  `lib/utils/constants.dart` with your real contact details before
  shipping.

## Reusing this for another business

Everything business-specific is deliberately kept in a small, fixed set of
places — nothing about products, orders, inventory, or the framing workflow
is hardcoded, so a different small business (not even necessarily photo
framing) can reuse this as-is by touching only these files:

1. **`lib/utils/constants.dart`** — `appName`, `supportPhone`,
   `supportEmail`, `defaultProductCategories`, and (see step 3/4 above) your
   own `cloudinaryCloudName` / `cloudinaryUploadPreset` / `googleWebClientId`.
2. **`lib/utils/theme.dart`** — `AppColors.primary` / `accent` and friends,
   if you want different brand colors than the walnut-brown/pine-green
   default.
3. **`lib/firebase_options.dart`** — don't hand-edit this; re-run
   `flutterfire configure` against your *own* Firebase project (see step 3
   above) and it regenerates this file for you.
4. **`web/manifest.json`** — `name`, `short_name`, `description`,
   `background_color`, `theme_color` (should match `AppColors.primary`).
5. **`web/index.html`** — `<title>`, the `description` meta tag, and
   `apple-mobile-web-app-title` (shown under the icon after "Add to Home
   Screen" on iOS).
6. **`functions/index.js`** — the `BUSINESS_NAME` constant near the top
   (only used in push-notification text).
7. **App icons** — replace `web/icons/Icon-*.png` (and the Android/iOS
   launcher icons once you've run `flutter create` per step 1) with the new
   business's logo.
8. **`android/app/build.gradle` / `ios` bundle ID** — give the new business
   its own `applicationId`/bundle ID rather than shipping under
   `com.himachalphotohouse.*` (only matters if you're publishing to an app
   store — installing via "Add to Home Screen" on the web build works
   regardless of the bundle ID).

Every other file — the Firestore rules/models/screens/providers — is
generic ordering/inventory logic and needs no changes.

## Notes & things you may want next

- Payments are manual for launch (per your choice) — when you're ready for
  in-app UPI/card payments, Razorpay has a solid Flutter SDK and works
  well with this order model.
- Ratings/reviews fields exist on `Product` but there's no UI yet for
  customers to leave a review — easy to add later as a form on the order
  detail screen once an order is delivered.
- Consider adding a wishlist and push-notification-based "back in stock"
  alerts as your catalog grows.
