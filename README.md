# Smart Student Planner

An offline-first Flutter planner for students. Accounts, preferences, and planner
records are stored in a versioned SQLite database on the device; there is no
Firebase, Supabase, or cloud account service.

## Run locally

```shell
flutter pub get
flutter run
```

The Android/iOS app is the primary target. Desktop development uses
`sqflite_common_ffi`; scheduled notifications depend on the target platform and
the OS notification permission. Android notification scheduling is configured
with compile SDK 37 and a boot receiver so reminders survive a device restart.

## Included features

- Local registration/login, password changes, profile editing, and optional
  remembered sign-in. Passwords are stored as salted hashes; this is device-local
  authentication, not cloud account security.
- SQLite persistence with foreign keys, per-user records, and schema migrations.
- CRUD/search/filter flows for subjects, tasks, assignments, exams, weekly study
  sessions, and favorite notes.
- Dashboard counts and study history, month/week/day calendar views, Pomodoro
  focus timer, and calculated progress analytics.
- Local reminders for tasks, assignments, exams, and recurring weekly study
  sessions, subject to notification permissions.
- Light/dark themes, JSON backup export through the device share sheet,
  paste-from-backup import, and confirmed local data clearing.

## Data location and backups

The SQLite database is managed by `sqflite` in the app's private data directory.
The JSON export is temporarily written beside that database as
`smart_student_planner_export.json` and opened in the device share sheet. Import
accepts pasted JSON and replaces the current planner data for the signed-in
local user; the import flow asks for confirmation first.

## Project layout

- `lib/core/database/`: versioned schema and local repository operations
- `lib/core/services/`: local reminder scheduling
- `lib/screens/`: authentication, navigation, planner pages, and reusable CRUD
- `test/`: widget and SQLite repository tests
