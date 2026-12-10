# PODA

PODA checks whether a medicine pack is genuine. Each registered pack carries an NFC tag and a QR code holding a random product code. Anyone can scan it with the app. No account is needed. The app then reports whether the pack is:

| Result | Meaning |
|---|---|
| **Genuine** | Registered, in date, not recalled |
| **Not registered** | The code isn't in the database: likely counterfeit |
| **Expired** | Registered, but past its expiry date |
| **Recalled** | The supplier has recalled it (the reason is shown) |
| **Suspicious** | Scanned on more than 5 different phones: the tag has probably been copied onto fake packs |
| **Unreadable** | The tag or code doesn't contain a valid product code |

Staff (pharmacies and suppliers) sign in to register products, write tags, print QR codes, recall products, and watch a dashboard.

## Features

**Public app**
- Check a pack by NFC tag, QR code (for phones without NFC), or by typing the code
- Clear result screen with advice on what to do
- Check history stored on the phone (works offline)
- If the phone is offline, packs it has checked before still return a result, marked as possibly out of date
- English and French; light and dark mode

**Admin app**
- Dashboard: stock counts (expiring soon, expired, recalled, flagged), checks per day for the last week, and a "needs attention" list
- Product list with search and filters
- Register a product: the app generates a code that can't be guessed, writes it to the tag *before* saving, and can optionally lock the tag so nobody can overwrite it
- Product page: live scan activity, QR code to print, write another tag, recall/cancel recall, clear a copy flag, edit, delete

## Project layout

```
lib/
  main.dart, app.dart        Start-up, theme, languages, auth gate (public vs admin app)
  core/                      Constants, theme, all text (strings.dart), service locator
  models/                    Drug, verification result and rules
  services/                  NFC, Firestore, auth, history, settings, ID generation, tag parsing
  features/                  Screens: verify, history, settings, auth, admin
  widgets/common.dart        Shared UI pieces
test/                        Unit and widget tests
firestore.rules              Database security rules
```

## Setup

### 1. Flutter
Install Flutter (stable channel), then:

```sh
flutter pub get
flutter test
flutter run
```

NFC only works on a real phone. The emulator can run everything else, including the QR flow if the emulator has a camera.

### 2. Firebase
The Android app is already connected to Firebase project `meddapp-751a7` through `android/app/google-services.json`, as app ID `com.example.work`. **Don't change the app ID** unless you first register the new one in the Firebase console and download a new `google-services.json`.

In the Firebase console:
1. **Authentication**: enable Email/Password and create a user for each staff member.
2. **Firestore → `admin` collection**: for each staff member, add a document whose ID is their sign-in email in lowercase, with fields `firstname` and `lastname`. Only these accounts can open the admin app; any other account that signs in is signed straight back out.
3. **Security rules**: deploy the rules in this repo:
   ```sh
   npm install -g firebase-tools
   firebase login
   firebase use meddapp-751a7
   firebase deploy --only firestore:rules
   ```
   Without these rules the database is only as safe as whatever rules are currently set in the console.

### 3. iOS (if needed)
- Add `GoogleService-Info.plist` from the Firebase console to `ios/Runner/`.
- In Xcode, add the **Near Field Communication Tag Reading** capability to the Runner target.
- Set the iOS deployment target to 13.0 or later.

## Data model

`drugs/{productCode}`

| Field | Type | Notes |
|---|---|---|
| `name`, `manufacturer`, `batch` | string | |
| `expiry` | string `yyyy-MM-dd` | Same format as the original app, so old records still work |
| `recalled`, `recallReason` | bool, string | |
| `scanCount` | number | Total checks |
| `devices` | string[] | Anonymous IDs of phones that checked it (up to 50) |
| `lastScanAt`, `createdAt` | timestamp | |
| `createdBy` | string | Admin email |

`scans/{auto}` holds one entry per check: `drugId`, `deviceId`, `result`, `method`, `at`. Only admins can read it.

`admin/{email}` holds `firstname` and `lastname`. Manage it in the console only.

## Security notes and next steps

- **Cloned tags.** Ordinary NFC tags can be copied. PODA limits the damage in three ways: codes are random and can't be guessed, every check is counted, and a code seen on too many phones is flagged as suspicious (the threshold is `kMaxDevicesBeforeFlag` in `lib/core/constants.dart`). The complete fix is tags that can't be cloned, such as **NTAG 424 DNA**, which produce a signed message that changes on every tap. A Cloud Function then checks the signature. That needs the Firebase Blaze plan.
- **Public writes.** Anyone can add scan logs and bump scan counters, within the limits set by `firestore.rules`. To make abuse harder, enable Firebase **App Check** and/or anonymous auth.
- **Release signing.** `android/app/build.gradle` still signs release builds with the debug key. Add a real keystore before publishing.

## Migrating from v1

The original screens are kept in `../medapp-original-backup`. Existing `drugs` records keep working: missing fields get sensible defaults. Tags written by v1 also still read correctly, because the new reader decodes the NFC text record properly instead of assuming a 2-letter language code.
