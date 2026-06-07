# Study Sprint — Technical Plan

**Version:** 1.0  
**Date:** June 2026  
**Stack:** Flutter 3.x / Dart SDK ^3.11.0

---

## 1. Current State vs Target Architecture

The app currently works with a flat structure — all logic lives inside `dashboard_page.dart` alongside the UI. This is fine for the current scope but will become hard to maintain as features grow (Pomodoro, charts, notifications).

The plan below defines a **clean architecture** target with separated layers, while keeping migration incremental and non-breaking.

---

## 2. Dependencies

### Current (`pubspec.yaml`)

| Package | Version | Role |
|---|---|---|
| `flutter` | SDK | UI framework |
| `shared_preferences` | ^2.2.3 | Local key-value persistence |
| `cupertino_icons` | ^1.0.8 | iOS-style icon set |

### Recommended Additions (by feature)

| Package | Version | When to add | Role |
|---|---|---|---|
| `provider` | ^6.1.2 | Now (clean arch) | State management — lifts logic out of widgets |
| `fl_chart` | ^0.69.0 | Weekly charts feature | Bar/line charts for study history |
| `flutter_local_notifications` | ^17.2.4 | Reminder feature | Daily streak reminder notifications |
| `intl` | ^0.19.0 | Charts / history | Date formatting utilities |
| `uuid` | ^4.4.2 | Session history | Unique IDs for stored session records |

Add packages with:
```bash
flutter pub add provider
flutter pub add fl_chart
# etc.
```

---

## 3. Target Folder Structure (Clean Architecture)

```
lib/
├── main.dart                         # App entry point
│
├── models/                           # Pure data classes, no Flutter imports
│   ├── subject.dart                  # Subject (id, name, totalSeconds)
│   └── study_session.dart            # StudySession (subjectId, date, durationSeconds)
│
├── services/                         # Business logic, no UI
│   ├── storage_service.dart          # All shared_preferences read/write
│   ├── timer_service.dart            # Timer.periodic logic, start/stop/tick
│   └── streak_service.dart           # Streak increment / reset / date comparison
│
├── providers/                        # State management (ChangeNotifier)
│   └── dashboard_provider.dart       # Exposes subjects, timer state, stats to UI
│
└── screen/                           # UI only — reads from providers, calls methods
    ├── welcome_page.dart
    ├── dashboard_page.dart
    └── widgets/                      # Reusable UI components
        ├── glass_card.dart
        ├── subject_tile.dart
        ├── active_session_card.dart
        └── stats_card.dart
```

### Layer Responsibilities

| Layer | Knows about | Does NOT know about |
|---|---|---|
| `models/` | Dart primitives only | Flutter, services, UI |
| `services/` | Models, `dart:async`, `shared_preferences` | Flutter widgets, providers |
| `providers/` | Services, models, `ChangeNotifier` | Specific widget trees |
| `screen/` | Providers via `context.watch` / `context.read` | Services directly |

---

## 4. Data Models

### `Subject`
```dart
class Subject {
  final String id;           // UUID, stable across renames
  String name;
  int totalSeconds;          // Cumulative study time

  Subject({
    required this.id,
    required this.name,
    this.totalSeconds = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'totalSeconds': totalSeconds,
  };

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
    id: json['id'] as String,
    name: json['name'] as String,
    totalSeconds: json['totalSeconds'] as int,
  );
}
```

### `StudySession`
```dart
class StudySession {
  final String id;
  final String subjectId;
  final DateTime date;
  final int durationSeconds;

  // toJson / fromJson for history persistence
}
```

---

## 5. Timer Logic — How It Works

This is the core interaction between the timer and the subject list.

### State machine

```
IDLE ──[startSession(subject)]──► RUNNING
         │
RUNNING ──[stopSession()]──────► IDLE
         │
RUNNING ──[startSession(other)]─► RUNNING  (cancels previous, starts new)
```

### `TimerService`

```dart
class TimerService {
  Timer? _timer;
  int _elapsed = 0;                          // seconds since session start
  String? _activeSubjectId;

  // Callback the provider listens to for every tick
  void Function(String subjectId, int elapsed)? onTick;
  void Function()? onStop;

  void start(String subjectId) {
    _timer?.cancel();
    _elapsed = 0;
    _activeSubjectId = subjectId;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed++;
      onTick?.call(subjectId, _elapsed);
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _activeSubjectId = null;
    onStop?.call();
  }

  bool get isRunning => _timer != null;
  String? get activeSubjectId => _activeSubjectId;
  int get elapsed => _elapsed;
}
```

### `StorageService` — key methods

```dart
class StorageService {
  static const _keySubjects        = 'subjects_v2';   // versioned key
  static const _keyTotalToday      = 'total_seconds_today';
  static const _keyStreak          = 'streak';
  static const _keyLastStudiedDate = 'last_studied_date';

  Future<List<Subject>> loadSubjects() async { ... }
  Future<void> saveSubjects(List<Subject> subjects) async { ... }

  Future<int> loadTotalSecondsToday() async { ... }
  Future<void> saveTotalSecondsToday(int seconds) async { ... }

  Future<int> loadStreak() async { ... }
  Future<void> saveStreak(int streak) async { ... }

  Future<String?> loadLastStudiedDate() async { ... }
  Future<void> saveLastStudiedDate(String date) async { ... }
}
```

### `DashboardProvider` — ties it together

```dart
class DashboardProvider extends ChangeNotifier {
  final StorageService _storage;
  final TimerService _timerService;
  final StreakService _streakService;

  List<Subject> subjects = [];
  int totalSecondsToday = 0;
  int streak = 0;
  int sessionElapsed = 0;
  Subject? activeSubject;
  String aiTip = "Start a 25-minute focused study session 🚀";

  DashboardProvider(this._storage, this._timerService, this._streakService) {
    _timerService.onTick = _handleTick;
    _timerService.onStop = _handleStop;
  }

  Future<void> init() async {
    subjects          = await _storage.loadSubjects();
    totalSecondsToday = await _storage.loadTotalSecondsToday();
    streak            = await _storage.loadStreak();
    notifyListeners();
  }

  void startSession(Subject subject) {
    activeSubject = subject;
    aiTip = "Focus on ${subject.name} for better retention 🧠";
    _timerService.start(subject.id);
    _streakService.updateStreak();       // increments if new day
    notifyListeners();
  }

  void stopSession() {
    _timerService.stop();
  }

  void _handleTick(String subjectId, int elapsed) {
    sessionElapsed = elapsed;
    totalSecondsToday++;

    final subject = subjects.firstWhere((s) => s.id == subjectId);
    subject.totalSeconds++;

    // Persist every 10 seconds
    if (elapsed % 10 == 0) _flushToStorage();

    notifyListeners();
  }

  void _handleStop() {
    aiTip = "Great job! Take a short break ☕";
    activeSubject = null;
    sessionElapsed = 0;
    _flushToStorage();
    notifyListeners();
  }

  Future<void> addSubject(String name) async {
    subjects.add(Subject(id: const Uuid().v4(), name: name));
    await _storage.saveSubjects(subjects);
    notifyListeners();
  }

  Future<void> deleteSubject(int index) async {
    subjects.removeAt(index);
    await _storage.saveSubjects(subjects);
    notifyListeners();
  }

  Future<void> _flushToStorage() async {
    await _storage.saveSubjects(subjects);
    await _storage.saveTotalSecondsToday(totalSecondsToday);
    await _storage.saveStreak(streak);
    await _storage.saveLastStudiedDate(_todayString());
  }
}
```

---

## 6. Widget → Provider Binding

With `provider` registered in `main.dart`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  final provider = DashboardProvider(
    storage,
    TimerService(),
    StreakService(storage),
  )..init();

  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: const StudySprintApp(),
    ),
  );
}
```

In `DashboardPage`:

```dart
// Read state (rebuilds on change)
final provider = context.watch<DashboardProvider>();

// Call actions (no rebuild triggered here)
context.read<DashboardProvider>().startSession(subject);
```

---

## 7. Migration Path (Incremental)

The current flat `dashboard_page.dart` works and can be migrated without breaking anything:

| Step | What to do | Risk |
|---|---|---|
| 1 | Extract `GlassCard`, `SubjectTile`, `ActiveSessionCard` into `widgets/` | Zero — pure UI refactor |
| 2 | Create `Subject` model, replace `List<String>` + `Map<String,int>` | Low — internal data shape change |
| 3 | Create `StorageService`, move all `SharedPreferences` calls there | Low — same keys, same behavior |
| 4 | Create `TimerService`, move `Timer.periodic` logic there | Medium — test timer callbacks |
| 5 | Create `DashboardProvider`, wire up via `provider` package | Medium — swap `setState` for `notifyListeners` |
| 6 | `DashboardPage` reads from provider only | Low — final cleanup |

Each step can be done independently and tested before moving to the next.

---

## 8. Key Rules for This Codebase

- **No business logic in widgets.** Widgets call provider methods and display state.
- **No Flutter imports in `models/` or `services/`.** Keep them pure Dart.
- **Storage keys are versioned** (e.g., `subjects_v2`) so schema changes don't corrupt existing installs.
- **Timer lives in a service**, not a widget — so it survives widget rebuilds.
- **Persist on stop, throttle during ticks** — write every 10s during sessions, always flush on `stopSession`.
