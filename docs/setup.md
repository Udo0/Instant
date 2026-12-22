# Local Android setup

## Prerequisites

- Flutter SDK (the supplied lockfile requires Flutter >= 3.47.0 and Dart >= 3.13.0).
- Android SDK, Java 17, and a configured Android emulator or phone.
- Firebase CLI and FlutterFire CLI.
- Your own separate Firebase development project; do not reuse production or team credentials.

## Setup

From the repository root:

```powershell
cd mobile
flutter doctor
flutter create --platforms=android --org com.example --project-name instant --no-pub .
flutter pub get
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android --android-package-name=com.example.instant
flutter run
```

The supplied archive intentionally omitted generated Gradle wrappers, so the non-overwriting `flutter create` step regenerates platform tooling. Review any changes to platform files before committing. FlutterFire should generate `lib/firebase_options.dart`, Android Firebase configuration, and a local FlutterFire configuration; these are ignored.

Enable email/password authentication and Cloud Firestore in your **development** Firebase project. Register test accounts through the app. The legacy locally seeded demo accounts are not Firebase accounts, so they do not automatically work for sign-in. The current auth implementation creates a Firestore user profile with the selected role.

The separate `backend/` directory contains the original prototype Firestore rules and a project-neutral Firebase CLI configuration. Review the rules with your team and test them in a Firebase emulator or isolated project before any deployment. Do not deploy the original rules to production.

## Quality checks without cloud credentials

For static analysis only, copy the compile-only template:

```powershell
cd mobile
Copy-Item config/firebase_options.dart.template lib/firebase_options.dart
flutter pub get
flutter analyze
flutter test
```

The placeholder intentionally fails if used to run the app. Replace it by running FlutterFire configuration before launching the app. Never commit generated Firebase settings or account credentials.
