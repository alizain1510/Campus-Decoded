<p align="center">
  <img src="assets/images/logo.png" alt="Campus Decoded logo" width="140">
</p>

<h1 align="center">Campus Decoded</h1>

<p align="center"><b>Every student has a voice.</b></p>

Campus Decoded is a Flutter app for students of COMSATS University Islamabad,
Sahiwal Campus. Students can look up teachers and courses, read and write
reviews, and ask questions without showing their name to other students.

## The problem

Before every semester, students ask the same things: What is this teacher's
class like? How heavy is this course? Any tips for the quiz? The answers are
spread across group chats and depend on who you know. Campus Decoded puts them
in one place.

## Features

**For students**

- **Explore:** search teachers and courses, and open their profiles.
- **Ratings and reviews:** give stars, write a review, and answer optional
  questions.
  - Teachers: strictness, teaching clarity, workload, marks received, and
    whether you would take them again.
  - Courses: complexity, workload, marks received, and whether you would
    recommend the course.
- **Campus feed:** post a question, tag a teacher or course, comment, reply and
  vote.
- **Anonymous ID:** posts and reviews show an anonymous ID, not a name or email.
- **Activity:** see warnings and other notices from the admin.
- **Reporting:** report a post, comment or review, with a reason.
- **University sign-up:** only `@students.cuisahiwal.edu.pk` emails can register.

**For the admin**

- **Overview:** number of students, active students, posts and ratings.
- **Reports:** warn the author, remove the content, remove the student, or
  dismiss the report.
- **Removed students:** view and restore them.

## Built with

| Part | Technology |
|---|---|
| App | Flutter and Dart |
| Sign-in | Firebase Authentication |
| Database | Cloud Firestore |
| Notifications | Firebase Cloud Messaging |
| State | `ChangeNotifier` and `ListenableBuilder` (no extra packages) |

## Project structure

```
lib/
├── main.dart        App entry point
├── models/          Data classes (post, review, teacher, course, report...)
├── repositories/    All Firestore reads and writes
├── services/        Firebase Authentication and notifications
├── controllers/     Logic and state for each screen
├── views/
│   ├── screens/     Full pages
│   └── widgets/     Reusable parts
└── utils/           Colours, theme, validators and helpers

assets/data/         Teacher and course list, imported into Firestore
firestore.rules      Database security rules
test/                Automated tests
```

Screens talk to controllers, controllers talk to repositories, and only
repositories talk to Firestore.

## Privacy and security

- Posts, comments and reviews store a user ID and an anonymous ID, never a real
  name or email.
- `firestore.rules` checks every request: students can edit only their own posts
  and reviews, and only admins can open the list of reports.
- Removed students can no longer post, comment, vote or review.

## Run the project

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) with
Dart 3.13.5 or newer, and an Android phone or emulator.

```bash
git clone https://github.com/alizain1510/Campus-Decoded.git
cd Campus-Decoded
flutter pub get
flutter run
```

The app is developed and tested on Android.

To use your own Firebase project:

1. Create a Firebase project, then turn on Email/Password sign-in and Firestore.
2. Run `flutterfire configure` to replace the Firebase settings.
3. Publish the rules from `firestore.rules`.
4. To make an account an admin, add a document in the `admins` collection with
   that account's user ID as the document ID.

## Tests

```bash
flutter analyze
flutter test
```

## Team

- Ali Zain
- Shoaib Raza
- Abdullah

**Supervisor:** Mr. Ali Sher Kashif

COMSATS University Islamabad, Sahiwal Campus
