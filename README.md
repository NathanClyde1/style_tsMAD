# StyleTS

**Student:** SAM LING (BCS24020017)  
**Course:** CSS3344 Mobile Application Development — Lab 04  
**Intended repository:** https://github.com/NathanClyde1/style_ts

StyleTS is a local-first Android wardrobe app built with Flutter. Users register locally, choose a fashion aesthetic, take JPEG outfit photos, store them as SQLite BLOBs, browse a responsive masonry wardrobe, zoom into photos, delete outfits, and persist a Light/Dark theme preference using FlutterSecureStorage/Android Keystore.

## Requirements

- Flutter 3.47.8 or newer, with Dart 3.13.7 or newer (below Dart 4)
- Android Studio with Android SDK and emulator
- Java JDK 17 or newer
- Android minSdk 24 or newer

Check the environment:

```bash
flutter --version
flutter doctor
flutter doctor --android-licenses
```

## First-time project setup

The application source, tests, Android manifest, Kotlin activity, and app Gradle configuration are included. Flutter-generated files such as the Gradle wrapper and local SDK settings are machine-specific. From this folder, generate any missing platform scaffolding once:

```bash
flutter create --platforms=android --project-name style_ts .
flutter pub get
```

After generation, confirm that `android/app/build.gradle.kts` still contains `minSdk = 24` and that `applicationId` is `com.example.style_ts`. Do not lower the Dart SDK constraint to accommodate an old Flutter installation; upgrade Flutter instead.

## Run on Android

Start a Pixel 7/API 34 emulator (or another suitable device), identify its ID, and run:

```bash
flutter devices
flutter run -d emulator-5554
```

Replace `emulator-5554` with the actual device ID. Perform a full run after adding or changing native plugins; hot reload cannot install native plugin code.

## Checks

```bash
flutter analyze
flutter test -j 1 -r expanded
```

The test suite contains three database tests and eight phone/desktop UI layout tests. A successful local run should report 11 passing tests. The project was authored in an environment without Flutter, so these commands must be run on the student's development machine before submission.

## Database inspection

Run a debug build, then use Android Studio **App Inspection > Database Inspector**, or copy the database in PowerShell:

```powershell
cmd /c "adb exec-out run-as com.example.style_ts cat databases/styles.db > styles_android.db"
```

Open `styles_android.db` in DB Browser for SQLite and execute:

```sql
SELECT u.email, o.title, o.category,
       length(o.image) AS bytes,
       hex(substr(o.image, 1, 4)) AS start
FROM outfits o
JOIN users u ON u.id = o.user_id;
```

A JPEG returned by the camera should have a header beginning `FFD8FF`. The pulled `.db` file is excluded by `.gitignore` and must not be committed.

## Verify theme persistence

1. Log in, select an aesthetic, and open My Wardrobe.
2. Tap the sun/moon icon in the header.
3. Confirm that the interface changes between Light and Dark mode.
4. Stop and restart the app, then log in again.
5. The most recent theme choice should remain selected.

The preference is stored under `app_theme_mode` with the value `dark` or `light` in `lib/theme_prefs.dart`.

## Evidence to capture before submission

- Login and sign-up, including validation feedback
- Aesthetic selection with visibly different accent colours
- Empty and populated wardrobes; include at least four outfits in the populated view
- Camera preview and New fit sheet with a newly captured cover photo
- Full-screen outfit viewer and delete confirmation
- Light and Dark wardrobe views
- Database query output including owner, category, BLOB length, and JPEG header
- Terminal output from `flutter test -j 1 -r expanded`

## Publish to GitHub

Create a new **public** repository named `style_ts` at https://github.com/new. Leave it empty (do not initialise it with a README, licence, or `.gitignore`). Then run:

```bash
git init
git add .
git commit -m "Complete StyleTS camera, SQLite, tests, and persistent themes"
git branch -M main
git remote add origin https://github.com/NathanClyde1/style_ts.git
git push -u origin main
```

Authenticate through GitHub's normal secure sign-in flow when prompted. Do not commit access tokens, database files, `.dart_tool`, `build`, `.idea`, or `local.properties`.

## Project structure

- `lib/main.dart` — startup, screen selection, theme loading and toggling
- `lib/models.dart` — Aesthetic, User, Outfit, and AuthException
- `lib/theme.dart` — shared Light/Dark ThemeData and reusable widgets
- `lib/theme_prefs.dart` — encrypted theme preference
- `lib/database.dart` — SQLite schema, authentication, and outfit queries
- `lib/camera_screen.dart` — permission, lifecycle, preview, and capture
- `lib/auth_screen.dart` — login and registration
- `lib/aesthetic_screen.dart` — aesthetic grid and dynamic accent
- `lib/wardrobe_screen.dart` — filtered wardrobe, Back handling, theme toggle
- `lib/add_outfit_sheet.dart` — photo, title, notes, and saving
- `lib/outfit_view_page.dart` — Hero viewer, zoom, and deletion
- `test/db_test.dart` — three database tests
- `test/ui_test.dart` — eight responsive UI tests
