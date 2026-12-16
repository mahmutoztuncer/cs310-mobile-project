# CoSUtudy

**Find study partners and project teammates on your campus.**

CS310 Mobile Application Development · Sabancı University · Group 36

CoSUtudy brings campus study sessions and course project announcements into one place. Students can search by course code, filter by announcement type, view details, and find others to work with.

[Design in Figma](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1) · [Contribution workflow](CONTRIBUTING.md)

## Current development

**Step 3 — Firebase data layer.** Firebase Authentication handles signup, login, session restoration, and logout. Cloud Firestore stores user profiles, announcements, and participation. Home reads announcements from Firestore, and users can create, edit, join, leave, and delete announcements according to their role.

## App experience

| Screen | Purpose |
| --- | --- |
| Log In / Sign Up | Enter university account details and access the app |
| Home | Browse announcements and filter by course code or type |
| Announcement Details | View session or project information, participants, and available places, then join or leave |
| Create Announcement | Enter a study session or project team request with a title, course, description, and capacity |
| My Announcements | View created and joined announcements and manage owned posts |
| Profile | View account information, edit your name and student ID, and access announcement activity |

Study sessions also include a meeting location, date, and time. The participation flow supports direct joining and leaving, capacity limits, and deleting owned announcements.

## Run the Flutter UI

### Requirements

- **Flutter 3.47.7** (stable channel) with **Dart 3.13.5**. This is the version the team used to build and test the app.
- Android Studio with an Android emulator, or a connected Android device. The team Firebase configuration targets Android.
- Git.

### Steps

```bash
git clone https://github.com/mahmutoztuncer/cs310-mobile-project.git
cd cs310-mobile-project
flutter --version   # verify that the bundled Dart SDK satisfies pubspec.yaml
flutter doctor
flutter pub get
flutter devices
flutter run -d emulator-5554  # replace with your Android device ID
```

New users can sign up with a Sabancı University email, full name, numeric student ID, and password. Returning users can sign in with their registered email and password. An existing Firebase session is restored when the app opens. Firebase Authentication and Cloud Firestore require an internet connection.

### Check changes

Run these commands from the project root after installing dependencies.

```bash
flutter analyze
flutter test
```

The tests cover form validation, authentication flows, profile editing, and a narrow dark layout.

## Code organization

The Flutter app uses the following structure.

```text
lib/
  main.dart          Application entry point and theme
  routes.dart        Named routes
  models/            Announcement and user profile models
  providers/         Authentication, announcements, and theme state
  services/          Firebase and Firestore access
  screens/           App screens and bottom-navigation shell
  utils/             Shared colors, text styles, spacing, and helpers
  widgets/           Reusable UI components
fonts/               Poppins font files (custom app font)
test/                Flutter tests
android/             Android project
firestore.rules      Firestore access rules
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

The user service provides profile creation, lookup, and updates at `users/{uid}`. The document ID is the Firebase Auth UID. The profile stores the user's full name, student ID, and university email. Firebase Auth manages passwords and provides the UID to the registration and profile flows. Profile edits pass through AuthProvider and UserService, and the provider refreshes the visible account information after the write succeeds.

[Firestore security rules](firestore.rules) restrict profile access to the account owner. Signed-in users can read announcements and manage their own participation. Announcement owners can edit and delete their posts.

## Project documents

- [Figma wireframes and navigation design](https://www.figma.com/design/TpMqaWalOgwPitaN44QkOc/CS310?node-id=0-1)
- [Step 1 project plan and checklist](PROJECT_PLAN.md)
- [Contribution and pull request workflow](CONTRIBUTING.md)

The project plan records the earlier proposal stage.
