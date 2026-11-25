# MyBudget — Flutter app

A real, native Flutter (Dart) app for MyBudget — runs on iOS, Android,
and desktop (macOS/Windows/Linux) from a single codebase. Same design
system as the earlier mockups: green + white palette, rounded cards,
soft shadows, bottom navigation with 5 tabs.

## What's inside

This zip contains the **Dart source only** (`lib/` + `pubspec.yaml`) —
not the native Android/iOS/desktop project folders. Those get generated
by the Flutter CLI in step 2 below (they're large, platform-specific,
and Flutter regenerates them for you, so there's no point shipping them
pre-built).

```
mybudget_flutter/
├── pubspec.yaml
└── lib/
    ├── main.dart
    ├── theme/app_colors.dart
    ├── widgets/
    │   ├── charts.dart          # progress ring + donut chart (CustomPainter)
    │   └── common.dart          # shared tiles: section header, month pill, tx row
    └── screens/
        ├── login_screen.dart
        ├── main_tabs.dart       # bottom nav shell (Home / Transactions / Budget / Reports / Profile)
        ├── home_screen.dart
        ├── add_transaction_screen.dart
        ├── budget_screen.dart
        ├── reports_screen.dart
        ├── history_screen.dart
        └── profile_screen.dart
```

No third-party packages are used beyond Flutter's own SDK (icons are
Material Icons, charts are hand-drawn with `CustomPainter`) — this keeps
setup simple and avoids version-mismatch issues.

## Setup

You'll need the **Flutter SDK** installed. If you don't have it yet:
https://docs.flutter.dev/get-started/install — pick your OS and follow
the installer. Then run `flutter doctor` in a terminal and fix anything
it flags (missing Xcode, missing Android SDK, etc. depending on which
platform you want to target).

### 1. Unzip and open in VS Code

```bash
cd mybudget_flutter
code .
```

Install the **Flutter** extension in VS Code if you haven't (Extensions
panel → search "Flutter" → install; it pulls in the Dart extension too).

### 2. Generate the native platform folders

This project only ships `lib/` and `pubspec.yaml`. Run this once to have
Flutter generate `android/`, `ios/`, `macos/`, `windows/`, `linux/`:

```bash
flutter create .
```

Run it from inside the `mybudget_flutter` folder. It's safe — it fills in
the missing native folders and will **not** overwrite your existing
`lib/` or `pubspec.yaml`.

### 3. Get packages

```bash
flutter pub get
```

### 4. Run it

**On your phone:**
- Enable developer mode / USB debugging (Android) and plug your phone in via USB, or
- Open the iOS Simulator / an Android emulator, or
- Use a physical iPhone with Xcode set up for device signing.

Then:
```bash
flutter devices        # confirm your device shows up
flutter run
```

Or in VS Code: open `lib/main.dart`, press **F5** (or use the "Run and
Debug" panel) and pick your device from the device selector in the
bottom status bar.

**On desktop** (macOS/Windows/Linux), enable the desktop platform once:
```bash
flutter config --enable-macos-desktop   # or --enable-windows-desktop / --enable-linux-desktop
flutter run -d macos                    # or windows / linux
```

## Notes

- All data (balances, transactions, budgets) is hardcoded directly in
  the screen files so you see the real UI immediately — swap in real
  state management (Provider, Riverpod, Bloc, a backend) when you're
  ready to make it functional.
- Colors live in `lib/theme/app_colors.dart` — change them there to
  reskin the whole app.
- Hot reload works as normal: save a file while `flutter run` is active
  and the app updates instantly on your device.
