<div align="center">

# QR Toolkit

**Scan. Create. Stay safe.**

An all-in-one QR and barcode app for Android that scans codes, checks links for scams before you open them, creates styled QR codes, and keeps your scan history private on your device.

</div>

---

## Table of Contents

- [Overview](#overview)
- [Screenshots](#screenshots)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Architecture & Project Structure](#architecture--project-structure)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Building a Release](#building-a-release)
- [Permissions](#permissions)
- [Privacy & Security](#privacy--security)
- [Known Limitations](#known-limitations)
- [Roadmap](#roadmap)
- [Author & License](#author--license)

---

## Overview

QR Toolkit combines everyday QR and barcode tasks in one app:

- **Scan** QR codes, barcodes, batches of codes, and printed text (OCR).
- **Protect** yourself with *Link Shield*, which gives every scanned URL a 0 to 100 safety score.
- **Create** styled QR codes (custom shapes, colors, logo) and export them as PNG, SVG or PDF.
- **Organize** scans with history, collections, a biometric-protected vault, and usage insights.

Scan data stays on the device. Users sign in with Firebase email and password; the scanning, history and vault features themselves do not upload anything.

## Screenshots

> Add your screenshots to `docs/screenshots/` and update the table below.

| Home | Scanner | Link Shield | Create | Insights |
|:---:|:---:|:---:|:---:|:---:|
| ![Home](docs/screenshots/home.png) | ![Scanner](docs/screenshots/scanner.png) | ![Link Shield](docs/screenshots/link_shield.png) | ![Create](docs/screenshots/create.png) | ![Insights](docs/screenshots/insights.png) |

---

## Features

### Scanning
- **Four scan modes:** QR, Barcode, Batch and Text (OCR).
- Torch, **1x to 5x zoom**, beep and vibration feedback.
- **Scan from gallery:** read a code from a photo. In Text mode the same button reads text from an image.
- **Continuous scan** keeps the camera running and saves each new code once (duplicates are skipped).
- **Batch scan** has its own screen with a small live camera, a running list, and **CSV export** when finished.
- Automatic type detection:

| | | |
|---|---|---|
| Link | Wi-Fi | Product |
| Text | Contact | Email |
| SMS | Phone | Location |
| Event | Payment | |

### Smart Actions
After a scan, the result screen offers the right action for that type:

| Type | Action |
|---|---|
| Link | Open link (with a warning if it looks risky) |
| Contact | Save contact (opens the contacts app with fields pre-filled) |
| Email / SMS / Phone | Send email, send SMS, call |
| Location | Open in Maps |
| Event | Add to calendar (fields pre-filled) |
| Wi-Fi | Copy password |
| Everything else | Copy, share, add a note, add to a collection |

### Link Shield
Every scanned URL gets a **0 to 100 safety score** (Safe / Caution / Risky) based on several checks:

- HTTPS check
- Suspicious domain patterns
- **Look-alike brand detection** that works offline (for example fake JazzCash, Easypaisa, HBL, UBL, Meezan, Alfalah, SadaPay, NayaPay, Daraz, NADRA, PayPal and WhatsApp sites)
- URL shortener detection (the real destination is hidden)
- Redirect check (follows up to 5 hops)
- **Google Safe Browsing** reputation check (optional, needs an API key, see [Configuration](#configuration))

How results are handled:
- If the online checks cannot run (offline or site unreachable), the report is marked **incomplete**, is never cached, and never scores above 70.
- **Auto-open links** (optional) opens a link only when it is verified Safe (score 80 or more). Otherwise it stops and shows the result.

### Product Lookup
Barcodes are looked up on **Open Food Facts**: name, brand, quantity, photo, **Nutri-Score (A to E)** and ingredients, with one-tap online search and price comparison.

### Payment QR Check
Merchant QR codes in the EMVCo format (used by Raast and most bank and wallet apps) are recognized as **Payment**. The app shows who you are about to pay and verifies the code's checksum, so an edited or damaged code can be spotted before you pay.

### Create Codes
Supported types: **Link, Wi-Fi, Contact, Email, SMS, Location, WhatsApp, Payment request and Event**, each with its own validated form.

Styling options:
- **Shape:** Square, Dots, Rounded, Liquid
- **Eyes:** Square, Rounded, Circle
- **Colors:** code color and background (including transparent)
- **Center logo** (error correction is raised automatically)
- **Export** as **PNG, SVG or PDF**
- Saved codes appear under **Recently created** and can be edited again

### History, Collections and Vault
- **History** with search, filters (All, Links, Wi-Fi, Products, Text) and date grouping, up to 500 scans.
- **Scan details:** QR image, content, scan time, auto-saved notes, share, delete.
- **CSV export** of history.
- **Collections:** custom folders with name, color and icon. Starter folders (Shopping, Wi-Fi, Events) are filled automatically when **Auto-organize** is on.
- **Private vault:** move any scan into a vault that opens only with fingerprint or device PIN.
- **Auto-delete:** remove scans older than 7, 30 or 90 days (or never).

### Insights
Live statistics from your own history (vault excluded) over 7, 30 or 90 days:
- Donut chart of scans by type
- Scans per day (per week for the 90-day range)
- Scan **streak**, most scanned **domain**, **busiest weekday**
- Share of checked links that were Safe

### Account
- **Firebase email and password** sign-up, login and **forgot-password** flow.
- Session is restored automatically; the user is asked to log in again only after logging out.
- Profile **photo and display name**, stored on the device per account.

### Look and Feel
- **Light, Dark and AMOLED** themes with a glass-style UI.
- All colors come from a single theme palette (`AppPalette`, a `ThemeExtension`), so every screen follows the selected theme.
- Splash, 3-page onboarding, and a camera permission screen with a "scan from gallery instead" option.

---

## Tech Stack

- **Flutter** (Dart 3) with **GetX** for state management, routing and dependency injection
- **Firebase Authentication** for email/password accounts

| Package | Used for |
|---|---|
| `mobile_scanner` | Camera scanning and reading codes from images |
| `google_mlkit_text_recognition` | Text mode (OCR) |
| `qr_flutter`, `qr` | QR images and the styled QR renderer |
| `pdf` | PDF export of QR codes |
| `local_auth` | Fingerprint / PIN for app lock and vault |
| `firebase_core`, `firebase_auth` | Account sign-up, login and password reset |
| `shared_preferences` | Settings and local data |
| `path_provider`, `file_picker`, `image_picker` | Files, backup import, gallery and camera photos |
| `share_plus`, `url_launcher`, `android_intent_plus` | Sharing, opening links, contacts and calendar |
| `permission_handler` | Camera permission |
| `http` | Link Shield and product lookup |
| `google_fonts` | Inter, Space Grotesk, JetBrains Mono |

---

## Architecture & Project Structure

The project is organized **feature-first**. Each feature owns its `controllers`, `views` and (where needed) `bindings`. Shared code lives in `core/`, and persistence is isolated in `data/` repositories.

**App flow**

```
First install:   Splash -> Onboarding -> Login -> Main
Logged in:       Splash -> Main
Logged out:      Splash -> Login
```

**Folder layout**

```
lib/
├── main.dart                  # Firebase + services setup, themes, app lock gate
├── app/routes/                # splash, onboarding, login, signup, forgot, permission, main
├── auth/                      # Firebase login, signup and forgot-password
│   ├── bindings/
│   ├── controllers/
│   └── views/
├── core/
│   ├── constants/             # spacing and radius values
│   ├── services/              # auth, profile, settings, storage, app lock,
│   │                          # backup, Link Shield, product lookup, day clock
│   ├── theme/                 # app_colors, app_palette, app_theme
│   ├── utils/                 # parsers, EMV QR, QR render, CSV export,
│   │                          # smart actions, URL helpers
│   └── widgets/               # glass card, glass nav, buttons, chips, ...
├── data/
│   ├── models/                # scan item/type, code type, QR style, collection
│   └── repositories/          # scans, created codes, collections
└── features/
    ├── splash/  onboarding/  permission/  main/
    ├── home/  scanner/  batch/
    ├── create/  history/  collection/  vault/
    └── insight/  settings/
```

---

## Getting Started

### Prerequisites

- A recent stable **Flutter SDK** (Dart `^3.12.2`, see `pubspec.yaml`)
- Android Studio or VS Code with the Flutter plugin
- An Android phone or emulator
- A **Firebase project** (see below)

### Installation

```bash
git clone <your-repository-url>
cd qr_toolkit
flutter pub get
```

### Firebase setup

Login and sign-up need a Firebase project with **Authentication > Email/Password** enabled.

1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication > Sign-in method > Email/Password**.
3. Register the Android app using the same package name as `applicationId` in `android/app/build.gradle.kts`.
4. Place the downloaded `google-services.json` in `android/app/`.
   (Alternatively run `flutterfire configure`.)

If Firebase is not set up, the app still starts and the login screen explains what is missing.

### Run

```bash
flutter run
```

---

## Configuration

### Safe Browsing key

Link Shield works without a key, but the Google Safe Browsing reputation check stays off (the report says so). To enable it, pass your own key at build time:

```bash
flutter run --dart-define=SAFE_BROWSING_KEY=YOUR_KEY
```

> Never commit your key. In Google Cloud Console, restrict it to the **Safe Browsing API** and to your app's package name.

### App icon

The launcher icon is generated from `assets/icon/` with `flutter_launcher_icons`:

```bash
dart run flutter_launcher_icons
```

---

## Building a Release

```bash
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols \
  --dart-define=SAFE_BROWSING_KEY=YOUR_KEY
```

This creates one smaller APK per CPU type in `build/app/outputs/flutter-apk/`. For most modern phones, install `app-arm64-v8a-release.apk`.

**Notes**
- If R8 reports missing ML Kit text recognizer classes (Chinese, Devanagari, Japanese, Korean), add `-dontwarn` rules for them in `android/app/proguard-rules.pro`. The release build type already points to that file.
- Keep the `build/symbols` folder: you need it to de-obfuscate crash stack traces.

---

## Permissions

| Permission | Why it is needed |
|---|---|
| `CAMERA` | Scanning QR codes, barcodes and text |
| `INTERNET` | Link Shield, product lookup, Firebase login |
| `USE_BIOMETRIC` | App lock and private vault |
| `VIBRATE` | Haptic feedback after a scan |
| `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` | Reading images and saving exports on older Android versions |

---

## Privacy & Security

- Scan history, collections, created codes and notes are stored **on the device only**. There is no cloud sync of scan data.
- Scanning itself runs on the phone. Network requests are made only for features that need them: **Link Shield** (the scanned site and Google Safe Browsing), **product lookup** (Open Food Facts), and **Firebase Authentication** (login).
- **App lock** uses the phone's fingerprint or PIN and locks again after the app has been in the background for a while.
- **Private vault** scans are excluded from Insights and are kept when history is cleared.
- **Backup and restore** uses a JSON file containing scans, collections, created codes and basic settings.
  - Restoring only **adds** missing items.
  - App lock and history auto-delete are deliberately excluded, so restoring a file can never turn the lock on or delete your scans.
  - Backups from a newer app version are rejected with a clear message.

---

## Known Limitations

- **Android only** for now. Other platform folders exist from the Flutter template but are not configured or tested.
- A login account is required to use the app.
- Release builds are currently signed with the **debug key** and the application ID is still `com.example.qr_toolkit`. Both must be changed before publishing (see Roadmap).
- Automated test coverage is minimal (`test/widget_test.dart` only).

---

## Roadmap

- [ ] Release on the Play Store (own signing key and unique application ID)
- [ ] Pro plan (the "Go Pro" card in Settings is a placeholder for now)
- [ ] Store listing and screenshots
- [ ] Unit tests for parsers, Link Shield scoring and EMV QR validation
- [ ] iOS support

---

## Author & License

**Author:** Shanza Rafique ([@your-handle](https://github.com/your-handle))

**License:** _Not specified yet._ Add a `LICENSE` file (for example MIT) before making the repository public.

---

<div align="center">

Built with Flutter

</div>