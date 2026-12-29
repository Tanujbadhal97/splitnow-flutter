# SplitNow Flutter (Android & iOS)

Zero-external-dependency native Flutter app connected directly to your live **SplitNow** backend:
- **Backend API**: `https://splitnow.cloud.run`
- **Firebase Project**: `dappled-tine-ctpdm`
- **Firestore Enterprise DB**: `splitnow-db`

## Features
- **Full Name + `+91` Mobile Number + Password** sign-up and sign-in (same accounts as the web app!)
- **English ↔ Hindi (`EN` / `हिंदी`)** switch everywhere, synced to `users_private.lang`
- **Obsidian Midnight + Electric Violet + Sunset Amber + Aqua-Mint** design with vector **SplitNow** logo
- **4-tab layout**: `Groups` | `Friends` | `Activity` | `Account`
- **Solo or multi-friend group creation** with embedded `+91` phone input
- **Join via invite code**, share invite via **WhatsApp / SMS / Email / Share sheet**, owner **Rotate / Revoke**
- **Expenses**: 4 split modes (`Equal`, `Exact`, `Percent`, `Shares`), 6 categories, 8 currencies (including zero-decimal `JPY`), exact integer-paise largest-remainder rounding, edit/delete with immutable `history` subcollection
- **Settlements**: `Who Owes Whom` transfers, partial/full payments, **UPI deep-link Pay**, undo settlement
- **Duplicate detection & 1-tap Merge** (auto-resplits equal expenses on the server via `/api/merge-member`)
- **Account**: `Saved` badge + `Edit`/`Cancel` for Phone & UPI ID (synced across groups via `/api/sync-profile`), CSV export / summary copy, **Delete my account & data** (`DELETE` confirmation)
- **Zero `pub.dev` dependencies** — pure Flutter SDK + `dart:io` REST + native `MethodChannel` intents (`upi://pay`, `https://wa.me/...`, `sms:`, `mailto:`, share sheet)

## Run locally
Because there are zero third-party packages, setup is instant on any machine with Flutter:

```bash
cd splitnow_flutter
flutter pub get
flutter run            # Android emulator/device or iOS simulator/device
flutter build apk --release   # Builds Android APK at build/app/outputs/flutter-apk/app-release.apk
```

## Pure Dart tests (zero dependencies)
```bash
dart run test/calc_test.dart
```

## Files
- `lib/main.dart` — bootstrap, dark Material 3 theme, auth gate
- `lib/theme/splitnow_theme.dart` — palette tokens, vector `SplitNowLogo`, `GroupTileIcon`
- `lib/models/models.dart` — Firestore-compatible data models
- `lib/calc/split_calc.dart` — exact integer-paise split, settlement, UPI, CSV & diff engine
- `lib/i18n/strings.dart` — complete EN ↔ HI strings
- `lib/services/api_client.dart` — `dart:io` JSON HTTP helper
- `lib/services/platform_intent.dart` — native Android/iOS `MethodChannel` intent bridge
- `lib/services/splitnow_store.dart` — Firebase Auth REST + Firestore Enterprise REST + Cloud Run API state store
- `lib/screens/` — Auth, Home Shell, Groups, Group Detail, Friends, Activity, Account
- `android/` — Gradle DSL project, manifest with `upi://pay` `<queries>`, `MainActivity.kt` intent handler, SplitNow launcher icon
- `ios/` — `Info.plist` with UPI/WhatsApp query schemes, `AppDelegate.swift` intent handler
