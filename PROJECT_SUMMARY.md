# Study Sprint — Project Summary

## Overview
Study Sprint is a Flutter mobile app that helps students track focused study sessions by subject, maintain daily streaks, and monitor total study time — all persisted locally across app restarts.

---

## Current Status
**Version:** 1.0.0+1  
**State:** In Development  
**Platform:** Android / iOS / Web (Flutter cross-platform)

---

## Screens

| Screen | File | Purpose |
|---|---|---|
| Welcome | `lib/screen/welcome_page.dart` | Landing page with app branding and entry point |
| Dashboard | `lib/screen/dashboard_page.dart` | Core app — subjects, timer, stats, tips |

---

## Key Features Implemented

- [x] Add and delete subjects
- [x] Per-subject live study timer
- [x] Daily total study time tracker
- [x] Consecutive day streak counter
- [x] Context-aware AI tips
- [x] Persist subjects and study time via `shared_preferences`
- [x] Auto streak increment / reset based on last studied date
- [x] Daily total resets on new day

---

## Dependencies

| Package | Version | Use |
|---|---|---|
| `flutter` | SDK | UI framework |
| `shared_preferences` | ^2.2.3 | Local data persistence |
| `cupertino_icons` | ^1.0.8 | iOS-style icons |

---

## Folder Structure

```
lib/
├── main.dart            # App entry, MaterialApp setup
└── screen/
    ├── welcome_page.dart
    └── dashboard_page.dart
```

---

## Planned Features

- [ ] Pomodoro mode (25 min focus / 5 min break)
- [ ] Weekly study charts
- [ ] Push notification reminders
- [ ] Dark mode
- [ ] Subject-level notes
