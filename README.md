# 📚 Study Sprint

> **Focus. Learn. Improve.**

A Flutter-based productivity app designed to help students manage their study sessions, track time per subject, and stay motivated through streaks and smart tips.

---

## 🧩 The Problem It Solves

Students often struggle to stay consistent, track how much time they actually spend on each subject, and maintain momentum across study sessions. Existing tools are either too complex or not built with a student's workflow in mind.

**Study Sprint** solves this by giving students a clean, distraction-free space to:
- Organize their subjects in one place
- Start timed sessions with a single tap
- Monitor daily study time and streaks
- Receive contextual tips to stay focused

---

## ✨ Features

| Feature | Description |
|---|---|
| 🎯 Subject Manager | Add and delete subjects dynamically |
| ⏱ Live Session Timer | Start a per-subject stopwatch that tracks elapsed time in real time |
| 📊 Daily Stats | See total minutes studied today and how many subjects are active |
| 🔥 Streak Tracker | Tracks consecutive study days to build consistency |
| 💡 AI-style Tips | Context-aware motivational tips that update based on session state |
| 🎨 Gradient UI | Clean blue-to-purple gradient design with glassmorphism-inspired cards |

---

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| Framework | [Flutter](https://flutter.dev/) 3.x |
| Language | Dart (SDK `^3.11.0`) |
| State Management | Flutter `setState` (built-in) |
| Local Storage | [`shared_preferences`](https://pub.dev/packages/shared_preferences) `^2.2.3` |
| Timers | Dart `dart:async` — `Timer.periodic` |
| UI | Material Design 3, custom gradient containers, glassmorphism cards |
| Icons | Material Icons + Cupertino Icons `^1.0.8` |

---

## 📁 Project Structure

```
studysprint/
├── lib/
│   ├── main.dart               # App entry point, MaterialApp setup
│   └── screen/
│       ├── welcome_page.dart   # Splash/landing screen with Get Started CTA
│       └── dashboard_page.dart # Core dashboard: subjects, timer, stats, tips
├── test/
│   └── widget_test.dart        # Default Flutter widget tests
├── pubspec.yaml                # Dependencies and project config
└── README.md
```

---

## 🚀 Setup & Installation

### Prerequisites

Make sure you have the following installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `>=3.11.0`
- [Dart SDK](https://dart.dev/get-dart) (bundled with Flutter)
- Android Studio / VS Code with the Flutter extension
- An emulator or physical device (Android/iOS/Web)

### Steps

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/studysprint.git
   cd studysprint
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # On a connected device or emulator
   flutter run

   # For web
   flutter run -d chrome

   # For a specific device
   flutter run -d <device-id>
   ```

4. **Build a release APK** (optional)
   ```bash
   flutter build apk --release
   ```

---

## 📸 Screens

| Welcome Screen | Dashboard |
|---|---|
| Gradient landing page with app logo and tagline | Subject list, live timer, daily stats, and AI tips |

---

## 🔮 Planned Improvements

- [ ] Persist subjects and session history using `shared_preferences`
- [ ] Pomodoro mode (25-min focus / 5-min break cycles)
- [ ] Push notifications for study reminders
- [ ] Charts to visualize weekly study patterns
- [ ] Dark mode support

---

## 🤝 Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you'd like to change.

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).
