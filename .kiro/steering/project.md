---
inclusion: always
---

# Study Sprint — Project Steering

## What This Project Is
Study Sprint is a Flutter mobile app that helps students track focused, subject-specific study sessions. It is fully offline, requires no account, and persists all data locally via `shared_preferences`.

## Tech Stack
- **Framework:** Flutter 3.x / Dart SDK `^3.11.0`
- **State management:** Flutter `setState` (no provider package yet)
- **Storage:** `shared_preferences ^2.2.3`
- **UI:** Material Design 3, custom gradient + glassmorphism cards
- **Platforms:** Android (primary), iOS, Web, Desktop

## Repository Structure
```
lib/
├── main.dart               ← App entry point
└── screen/
    ├── welcome_page.dart   ← Landing screen (StatelessWidget)
    └── dashboard_page.dart ← Core dashboard (StatefulWidget — all logic here)
test/
└── widget_test.dart        ← Smoke test
```

## Coding Conventions
- All business logic currently lives in `_DashboardPageState` inside `dashboard_page.dart`
- Do not introduce new packages without updating `pubspec.yaml` and this steering file
- Use `withValues(alpha: x)` not `withOpacity(x)` — the latter is deprecated in Flutter 3.x
- Subject names are the storage keys in `subjectTime` — never use the subject name as a UUID substitute in new features
- Storage keys are: `subjects`, `subject_time`, `total_seconds_today`, `streak`, `last_studied_date`
- Always pass an open `SharedPreferences` instance to methods that need it — do not call `getInstance()` independently inside methods that are already called from within an async prefs context

## Persistence Rules
- Write to storage on: session stop (immediate full flush), every 10 seconds during a session (throttled), subject add/delete (subjects key only)
- Use `Future.wait([...])` for parallel multi-key writes
- Guard all `setState` calls with `if (mounted)` when inside async methods

## Session State Machine
- Two states: IDLE and RUNNING
- Switching subjects mid-session must flush the previous subject's data before starting the new session
- `_stopSession(flush: false)` is only used when immediately followed by another write (e.g. subject deletion)

## What NOT to Do
- Do not add authentication or cloud sync without explicit requirement
- Do not add the `provider` package without following the migration plan in `TECHNICAL_PLAN.md`
- Do not store subject time under a different key format — it will break existing installs
