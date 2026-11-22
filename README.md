# CoSUtudy

**Find study partners and project teammates on your campus.**

CS310 Mobile Application Development · Sabancı University · Group 36

CoSUtudy brings campus study sessions and course project announcements into one place. Students can search by course code, filter by announcement type, view details, and find others to work with.

[Design in Figma](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1) · [Contribution workflow](CONTRIBUTING.md)

## Current development

**Step 2 — Flutter UI and navigation.** All Step 2 screens are implemented and merged into `main`: Log In, Sign Up, Home, Announcement Details, Create Announcement, My Announcements and Profile, with named routes, bottom navigation, shared styling, the custom Poppins font and a light/dark theme toggle. The screens use in-memory demo data; Firebase Authentication and Cloud Firestore are planned for backend integration in a later step.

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
flutter --version   # should report Flutter 3.47.7
flutter pub get
flutter devices
flutter run
```

The app opens at the Log In screen. Enter an email ending in `@sabanciuniv.edu` and a non-empty password. Login validates the fields and opens the main navigation. Sign Up additionally validates a full name, a numeric student ID, a password of at least six characters, and password confirmation. Demo account data resets when the app restarts.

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

## Planned backend

Firebase Authentication is planned for email/password accounts, and Cloud Firestore for users, announcements, and participation. The planned user record contains a user ID, name, student ID, and university email. Announcement records contain ownership, type, course code, content, capacity, status, and creation time, with location/date/time for study sessions. Participation associates users with announcements.

Implementation will need to handle simultaneous joins, duplicate participation, capacity limits, ownership permissions, validation, and failed requests. Password handling belongs to Firebase Authentication. Student IDs are intended for registration data.

## Project documents

- [Figma wireframes and navigation design](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1)
- [Step 1 project plan and checklist](PROJECT_PLAN.md)
- [Contribution and pull request workflow](CONTRIBUTING.md)

The project plan records the earlier proposal stage.
