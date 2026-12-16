# Everyday Tasks

Everyday Tasks is a Flutter app for gig workers on Android and iOS. Plan deliveries, client work, and other jobs in one list, with the nearest deadlines first.

## Features

- Register, log in, and reset your password with Firebase Authentication.
- Create, view, edit, and delete tasks with a title, description, due date, and priority.
- Mark tasks complete or incomplete. Filter by status, date, and priority, or search by title and description.
- Work offline with cached tasks. Cloud Firestore syncs changes when you reconnect and keeps each account’s tasks separate.

## Screenshots

| Login | My tasks | New task |
| :---: | :---: | :---: |
| <img src="task_screenshot/Screenshot_1797405434.png" alt="Email and password login" width="220"> | <img src="task_screenshot/Screenshot_1797405429.png" alt="Tasks grouped by due date" width="220"> | <img src="task_screenshot/Screenshot_1797405348.png" alt="New task with priority selection" width="220"> |

| Edit task | Calendar filter | Completed tasks |
| :---: | :---: | :---: |
| <img src="task_screenshot/Screenshot_1797405396.png" alt="Editing a task and its due date" width="220"> | <img src="task_screenshot/Screenshot_1797405410.png" alt="Tasks due on a selected date" width="220"> | <img src="task_screenshot/Screenshot_1797405426.png" alt="Completed tasks only" width="220"> |

[View all screenshots](task_screenshot/)

## Requirements

- Flutter 3.47 or newer with Dart 3.14.2 or newer in the 3.x series
- Android SDK and JDK 17 for Android, or macOS with Xcode and CocoaPods for iOS
- Firebase CLI, FlutterFire CLI, and a Firebase project

## Setup

1. In your own Firebase project, enable **Authentication → Email/Password** and create a **Cloud Firestore** database.
2. From the project root, install dependencies and configure Firebase. Select your project when prompted. Both platforms use `com.rajjani.everydaytasks`.

   ```sh
   flutter pub get
   cp firebase.example.json firebase.json
   firebase login
   flutterfire configure --platforms=android,ios
   ```

3. Review [firestore.rules](firestore.rules) and deploy them to your project. Replace `YOUR_PROJECT_ID` with the project selected above. This replaces the database’s active rules.

   ```sh
   firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
   ```

4. Start a simulator or connect a device, then run `flutter run`. For a physical iPhone, select your signing team in Xcode.

The app uses Riverpod for state management. The [source](lib/) separates domain logic, repositories, application state, and Material UI. Run `flutter analyze` and `flutter test` after setup.

## Android debug APK

To test on Android 7.0 or newer, build and install the debug APK on a connected device or emulator.

```sh
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

APKs and local Firebase settings are excluded from Git. For public testing, use a dedicated test Firebase project and attach the APK as `everyday-tasks-debug.apk` to a GitHub Release. The APK contains the Firebase client configuration used to build it.
