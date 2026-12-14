# CoSUtudy

**Find study partners and project teammates on your campus.**

CS310 Mobile Application Development · Sabancı University · Group 36

CoSUtudy brings campus study sessions and course project announcements into one place. Students can search by course code, filter by announcement type, view details, and find others to work with.

[Design in Figma](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1) · [Contribution workflow](CONTRIBUTING.md)

## Current development

**Step 3 — Firebase data layer.** The app initializes Firebase on Android and iOS. Home reads announcements from Cloud Firestore, and the announcement data layer supports creation, editing, deletion, and transactional join and leave operations. Login, Sign Up, and Profile currently use the local demo account while Firebase Authentication and Firestore profile integration are in progress.

## App experience

| Screen | Purpose |
| --- | --- |
| Log In / Sign Up | Enter university account details and access the app |
| Home | Browse announcements and filter by course code or type |
| Announcement Details | View session or project information, participants, and available places, then join or leave |
| Create Announcement | Enter a study session or project team request with a title, course, description, and capacity |
| My Announcements | View created and joined announcements and manage owned posts |
| Profile | View account information and access announcement activity |

Study sessions also include a meeting location, date, and time. The intended participation flow supports direct joining and leaving, capacity limits, and closing or deleting owned announcements.

## Run the Flutter UI

### Requirements

- **Flutter 3.47.7** (stable channel) with **Dart 3.13.5**. This is the version the team used to build and test the app.
- Android Studio or Xcode with an emulator/simulator, or a connected supported device. Building for iOS requires macOS and Xcode.
- Git.

### Steps

```bash
git clone https://github.com/mahmutoztuncer/cs310-mobile-project.git
cd cs310-mobile-project
flutter --version   # verify that the bundled Dart SDK satisfies pubspec.yaml
flutter doctor
flutter pub get
flutter devices
flutter run
```

The app opens at the Log In screen. Enter an email ending in `@sabanciuniv.edu` and a non-empty password. Login validates the fields and opens the main navigation. Sign Up additionally validates a full name, a numeric student ID, a password of at least six characters, and password confirmation. Demo account data resets when the app restarts.

The included Firebase client configuration points Android and iOS to the team project. The announcement screens require an internet connection to use Cloud Firestore.

### Check changes

Run these commands from the project root after installing dependencies.

```bash
flutter analyze
flutter test
```

The tests cover form validation, login navigation, sign-up/profile/logout flow, and a narrow dark layout.

## Code organization

The Flutter app uses the following structure.

```text
lib/
  main.dart          Application entry point and theme
  routes.dart        Named routes
  models/            Announcement model and sample data
  screens/           App screens and bottom-navigation shell
  utils/             Shared colors, text styles, spacing, and helpers
  widgets/           Reusable UI components
fonts/               Poppins font files (custom app font)
test/                Flutter tests
android/             Android project
ios/                 iOS project
```

## Team and responsibilities

The Step 2 coordinator is Ceylin Zeynep Yüksel. The responsibilities below follow the team's Step 2 allocation.

| Member | Design and implementation responsibilities |
| --- | --- |
| Ceylin Zeynep Yüksel | Home wireframe, announcement list and filters, `AnnouncementCard`, team coordination, TA communication, and combined submissions |
| Kerem Mısırlıoğlu | Details and My Announcements wireframes, join/leave interaction, tabs, and removal actions |
| Mahmut Öztunçer | Navigation flow diagram, shared theme and font setup, routes and bottom navigation, announcement model and placeholder data, README, and overflow/responsiveness checks |
| Ilgın Emci | Create Announcement wireframe and form, type selection, inline validation, and confirmation dialog |
| Gence Genceli | Login, Sign Up, and Profile wireframes and UI |

## Data and architecture

The announcement provider reads and writes the Firestore `announcements` collection through the announcement service. Join and leave use transactions, and each announcement stores its participants as IDs.

The user service provides profile creation, lookup, and updates at `users/{uid}`. The document ID is the Firebase Auth UID. The profile stores the user's full name, student ID, and university email. Firebase Auth will manage passwords and provide the UID to the registration and profile screens.

## Project documents

- [Figma wireframes and navigation design](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1)
- [Step 1 project plan and checklist](PROJECT_PLAN.md)
- [Contribution and pull request workflow](CONTRIBUTING.md)

The project plan records the earlier proposal stage.
