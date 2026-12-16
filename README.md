# Everyday Tasks

Everyday Tasks is a Flutter app for gig workers on Android and iOS. Plan deliveries, client work, and other jobs in one list, with the nearest deadlines first.

**[Watch the app preview on YouTube](https://youtube.com/shorts/sLMxeOAaD9U?feature=share)** 

**[Download Debug APK](https://drive.google.com/file/d/1v7h_Usi7CtlYoL6x8_0M2kGIT129_ayI/view?usp=sharing)**

On Android 7.0 or newer, tap **Download** in Google Drive, then open the APK to install Everyday Tasks. Use a test account and sample tasks when trying the app.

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

## Build your own Android debug APK

After setup, build and install the APK on a connected Android device or emulator.

```sh
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

APKs and local Firebase settings are excluded from Git. Each APK includes the Firebase client configuration used to build it.
