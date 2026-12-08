# Tiftim

Your personal tiffin & meal tracker for iOS and Android. Everything is stored locally on the phone — no account, no server.

## Features

- **Today** — tap Breakfast / Lunch / Dinner to log it; tap again (or Undo) to remove a mistaken log.
- **Reminders** — a notification per meal at a time you set, with a **Took it** button that logs the meal without opening the app. Each meal's reminder can be switched off.
- **Calendar** — month grid showing which meals were taken each day; tap a day to fix entries.
- **Spends** — cost of the current month so far, a projection, and every past month's total.
- **Settings** — price per meal (default ₹100 each), reminder times, theme, data reset.

## Run it on your phone

Install Flutter (already at `~/development/flutter`), then:

### Android

1. Install [Android Studio](https://developer.android.com/studio) (it brings the Android SDK), then run `flutter doctor --android-licenses`.
2. On the phone enable **Developer options → USB debugging** and plug it in.
3. Run:

```bash
flutter run --release
```

Or build an APK to copy onto the phone:

```bash
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

### iOS

1. Install **Xcode** from the App Store and run `sudo xcode-select -s /Applications/Xcode.app`, then `sudo gem install cocoapods` (or `brew install cocoapods`).
2. Open `ios/Runner.xcworkspace`, select the **Runner** target → **Signing & Capabilities**, and pick your Apple ID team (a free personal team works; the app then needs reinstalling every 7 days).
3. Plug in the iPhone, enable **Developer Mode** on it, then:

```bash
flutter run --release
```

Allow notifications when asked so meal reminders work.

## Development

```bash
flutter analyze
```

```bash
flutter test
```

App icons are generated from `assets/icon/` with `dart run flutter_launcher_icons`.
