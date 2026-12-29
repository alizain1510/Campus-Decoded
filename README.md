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

## Screenshots

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/screenshots/home.png" alt="Home feed with anonymous student posts" width="200"><br><b>Campus feed</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/explore.png" alt="Search and list of teachers and courses" width="200"><br><b>Explore</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/teacher_profile.png" alt="Teacher profile with ratings and averages" width="200"><br><b>Teacher profile</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/course_profile.png" alt="Course profile with ratings and instructors" width="200"><br><b>Course profile</b></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="docs/screenshots/rate.png" alt="Rating form with stars and optional questions" width="200"><br><b>Rate and review</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/ask.png" alt="Form for posting under an anonymous ID" width="200"><br><b>Ask anonymously</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/report.png" alt="List of reasons for reporting a post" width="200"><br><b>Report a post</b></td>
    <td align="center" width="25%"><img src="docs/screenshots/admin.png" alt="Admin overview with student, post and report counts" width="200"><br><b>Admin panel</b></td>
  </tr>
</table>

The app is still being tested, so many of the ratings shown are sample data. Some
names and IDs are hidden for privacy.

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
