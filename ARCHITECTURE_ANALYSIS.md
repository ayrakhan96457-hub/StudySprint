# Study Sprint — Full Reverse-Engineering Architecture Analysis

**Analyst:** Senior Software Architect (AI-assisted)  
**Date:** June 2026  
**Codebase Version:** 1.0.0+1  
**Method:** Strictly code-derived. No assumptions. Anything not found in the repository is explicitly marked.

---

## SECTION 1 — SYSTEM OVERVIEW

### 1.1 System Classification

**Type:** Single-tier monolithic mobile application  
**Pattern:** Flutter Widget-first with co-located business logic (flat architecture)  
**Deployment:** Client-only. No server, no backend, no network dependency of any kind found in codebase.

### 1.2 Entry Point

**File:** `lib/main.dart`

```dart
void main() {
  runApp(const StudySprintApp());
}
```

`main()` calls `runApp()` directly with no async initialization (no `WidgetsFlutterBinding.ensureInitialized()` present). This means all async work (storage loading) is deferred to the first widget's `initState`.

**Root widget:** `StudySprintApp` — a `StatelessWidget` that wraps `MaterialApp` with `home: WelcomePage()`.

### 1.3 Full Folder Structure

```
studysprint/
├── lib/                          ← All application source code
│   ├── main.dart                 ← App entry point
│   └── screen/
│       ├── welcome_page.dart     ← Screen 1: Landing/splash
│       └── dashboard_page.dart   ← Screen 2: Core feature screen
│
├── test/
│   └── widget_test.dart          ← Single smoke test
│
├── android/                      ← Flutter-generated Android host
├── ios/                          ← Flutter-generated iOS host
├── web/                          ← Flutter-generated Web host
├── linux/                        ← Flutter-generated Linux host
├── macos/                        ← Flutter-generated macOS host
├── windows/                      ← Flutter-generated Windows host
│
├── pubspec.yaml                  ← Dependency manifest
├── pubspec.lock                  ← Locked dependency versions
├── analysis_options.yaml         ← Dart lint config
├── .metadata                     ← Flutter tooling metadata
│
├── README.md                     ← Project documentation
├── PROJECT_SUMMARY.md            ← Feature summary
├── SPEC.md                       ← Functional specification
├── TECHNICAL_PLAN.md             ← Architecture plan (planned, not yet implemented)
├── IMPACT_STATEMENT.md           ← Project impact document
└── init                          ← [Content not inspected — binary or config file, uncertain]
```

> **Note:** `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/` are standard Flutter scaffold platform hosts. No custom native code was found in these directories beyond boilerplate.

### 1.4 Tech Stack — Confirmed from Codebase

| Layer | Technology | Evidence |
|---|---|---|
| UI Framework | Flutter (Material Design) | `pubspec.yaml`, all `.dart` files |
| Language | Dart SDK `^3.11.0` | `pubspec.yaml` environment section |
| Local Storage | `shared_preferences ^2.2.3` | `pubspec.yaml`, `dashboard_page.dart` imports |
| State Management | Flutter `setState` | `_DashboardPageState` throughout |
| Async | `dart:async` (`Timer.periodic`) | `dashboard_page.dart` import + usage |
| Serialization | `dart:convert` (`jsonEncode`/`jsonDecode`) | `dashboard_page.dart` import + usage |
| Icons | Material Icons + `cupertino_icons ^1.0.8` | `pubspec.yaml`, widget code |
| Linting | `flutter_lints ^6.0.0` | `pubspec.yaml` dev_dependencies |
| Testing | `flutter_test` SDK | `pubspec.yaml`, `widget_test.dart` |
| Version Control | Git | `.git/` directory present |

**Backend:** Not found in codebase.  
**Database:** Not found in codebase. Storage is key-value via `shared_preferences`.  
**External APIs:** Not found in codebase.  
**AI/ML modules:** Not found in codebase. The "AI Tip" feature is a hardcoded string that changes based on session state — it is NOT connected to any AI service.  
**Authentication / Authorization:** Not found in codebase.  
**Push notifications:** Not found in codebase.

---

## SECTION 2 — ARCHITECTURAL COMPONENTS

### 2.1 Component Map

```
┌─────────────────────────────────────────────────────┐
│                  Flutter Application                 │
│                                                      │
│  ┌──────────────────┐    ┌─────────────────────────┐ │
│  │   WelcomePage    │───►│     DashboardPage        │ │
│  │  (StatelessWidget│    │  (StatefulWidget)        │ │
│  │   — pure UI)     │    │                          │ │
│  └──────────────────┘    │  ┌───────────────────┐   │ │
│                          │  │  _DashboardPage   │   │ │
│                          │  │  State            │   │ │
│                          │  │                   │   │ │
│                          │  │  - subjects[]     │   │ │
│                          │  │  - subjectTime{}  │   │ │
│                          │  │  - sessionSeconds │   │ │
│                          │  │  - streak         │   │ │
│                          │  │  - totalToday     │   │ │
│                          │  │  - _isRunning     │   │ │
│                          │  │  - _isLoading     │   │ │
│                          │  │  - activeSubject  │   │ │
│                          │  │  - aiTip          │   │ │
│                          │  │                   │   │ │
│                          │  │  Timer.periodic   │   │ │
│                          │  └────────┬──────────┘   │ │
│                          └───────────┼──────────────┘ │
└──────────────────────────────────────┼────────────────┘
                                       │
                                       ▼
                          ┌────────────────────────┐
                          │   shared_preferences   │
                          │   (device local store) │
                          │                        │
                          │  subjects (JSON)        │
                          │  subject_time (JSON)    │
                          │  total_seconds_today    │
                          │  streak                 │
                          │  last_studied_date      │
                          └────────────────────────┘
```

### 2.2 Component Details

#### Component 1: `StudySprintApp`
- **File:** `lib/main.dart`
- **Type:** `StatelessWidget`
- **Purpose:** Root application widget. Configures `MaterialApp`, disables debug banner, sets `WelcomePage` as home.
- **Dependencies:** `flutter/material.dart`, `welcome_page.dart`
- **Business logic:** None.

#### Component 2: `WelcomePage`
- **File:** `lib/screen/welcome_page.dart`
- **Type:** `StatelessWidget`
- **Purpose:** Landing screen. Displays app branding (icon, title, tagline) and a single CTA button.
- **Navigation:** On button press, pushes `DashboardPage` via `Navigator.push` + `MaterialPageRoute`.
- **Dependencies:** `flutter/material.dart`, `dashboard_page.dart`
- **Business logic:** None. Pure presentation.
- **State:** None.

#### Component 3: `DashboardPage` + `_DashboardPageState`
- **File:** `lib/screen/dashboard_page.dart`
- **Type:** `StatefulWidget` + `State`
- **Purpose:** The entire application feature set lives here. Manages subjects, timer, persistence, streak, stats, and all UI.
- **Dependencies:** `dart:async`, `dart:convert`, `flutter/material.dart`, `shared_preferences`
- **Sub-widgets (inline, not extracted):**
  - `_glassCard()` — reusable frosted card container
  - `_statItem()` — emoji + value + label column
  - Active session card (inline in `build`)
  - Subject `ListView.builder` with `Card` + `ListTile`

#### Component 4: `shared_preferences` storage
- **Not a custom component** — third-party package wrapping platform key-value stores:
  - Android: `SharedPreferences`
  - iOS: `NSUserDefaults`
  - Web: `localStorage`
- **Keys used (5 total):**

| Key | Dart type stored | Encoded as |
|---|---|---|
| `subjects` | `List<String>` | JSON array string |
| `subject_time` | `Map<String, int>` | JSON object string |
| `total_seconds_today` | `int` | Native int |
| `streak` | `int` | Native int |
| `last_studied_date` | `String` | `YYYY-MM-DD` |

---

## SECTION 3 — END-TO-END DATA FLOW

### 3.1 Flow 1: App Launch → Dashboard Loaded

```
User opens app
    │
    ▼
main() → runApp(StudySprintApp)
    │
    ▼
MaterialApp renders WelcomePage
    │
User taps "Get Started"
    │
    ▼
Navigator.push → DashboardPage created
    │
    ▼
initState() → _loadData()
    │
    ▼
SharedPreferences.getInstance()          [async — I/O]
    │
    ├─ getString('subjects')        → jsonDecode → List<String>
    ├─ getString('subject_time')    → jsonDecode → Map<String,int>
    ├─ getInt('total_seconds_today')→ int  (reset to 0 if new day)
    ├─ getInt('streak')             → int
    └─ getString('last_studied_date')→ String (date check)
    │
    ▼
setState({ subjects, subjectTime, totalSecondsToday, streak, _isLoading=false })
    │
    ▼
Widget rebuilds → Dashboard renders with persisted data
```

### 3.2 Flow 2: User Starts a Study Session

```
User taps subject card (e.g. "Physics")
    │
    ▼
_startSession("Physics")
    │
    ├─ [if _isRunning && activeSubject != "Physics"]
    │       _timer.cancel()
    │       _flush(prefs)          ← saves previous subject's time first
    │
    ├─ SharedPreferences.getInstance()
    │       _updateStreak(prefs)
    │           ├─ read 'last_studied_date'
    │           ├─ compare to today and yesterday
    │           └─ setState({ streak++ or streak=1 })
    │
    ├─ setState({
    │       activeSubject = "Physics"
    │       sessionSeconds = 0
    │       _isRunning = true
    │       aiTip = "Focus on Physics for better retention 🧠"
    │   })
    │
    └─ Timer.periodic(1 second) starts
            │
            Every second:
            ├─ setState({
            │       sessionSeconds++
            │       totalSecondsToday++
            │       subjectTime["Physics"]++
            │   })
            │
            └─ if sessionSeconds % 10 == 0:
                    SharedPreferences.getInstance()
                    _flush(prefs)   ← throttled disk write
```

### 3.3 Flow 3: User Stops a Session

```
User taps "Stop Session"
    │
    ▼
_stopSession(flush: true)
    │
    ├─ _timer.cancel()
    ├─ _timer = null
    │
    ├─ setState({
    │       _isRunning = false
    │       activeSubject = null
    │       sessionSeconds = 0
    │       aiTip = "Great job! Take a short break ☕"
    │   })
    │
    └─ SharedPreferences.getInstance()
            _flush(prefs)    ← immediate full write
                ├─ setString('subjects', jsonEncode(subjects))
                ├─ setString('subject_time', jsonEncode(subjectTime))
                ├─ setInt('total_seconds_today', totalSecondsToday)
                ├─ setInt('streak', streak)
                └─ setString('last_studied_date', 'YYYY-MM-DD')
```

### 3.4 Mermaid Data Flow Diagram

```mermaid
flowchart TD
    A([User opens app]) --> B[main.dart: runApp]
    B --> C[WelcomePage rendered]
    C -->|Tap Get Started| D[DashboardPage created]
    D --> E[initState → _loadData]
    E --> F[(shared_preferences\nread all keys)]
    F -->|subjects JSON| G[jsonDecode → List]
    F -->|subject_time JSON| H[jsonDecode → Map]
    F -->|total_seconds_today int| I[int]
    F -->|streak int| J[int]
    F -->|last_studied_date string| K[date check]
    G & H & I & J & K --> L[setState → UI renders]

    L -->|Tap subject| M[_startSession]
    M --> N{Already running\ndifferent subject?}
    N -->|Yes| O[cancel timer\nflush prefs]
    N -->|No| P[_updateStreak]
    O --> P
    P --> Q[setState: isRunning=true\nactiveSubject set]
    Q --> R[Timer.periodic 1s]
    R -->|every second| S[setState: seconds++\ntotalToday++\nsubjectTime++]
    S -->|every 10s| T[(shared_preferences\nthrottled write)]
    S --> R

    R -->|Tap Stop| U[_stopSession]
    U --> V[cancel timer\nsetState: isRunning=false\nactiveSubject=null]
    V --> W[(shared_preferences\nimmediate full flush)]
    W --> L
```

---

## SECTION 4 — BUSINESS LOGIC

### 4.1 Streak Algorithm
**Location:** `_DashboardPageState._updateStreak()` — `dashboard_page.dart`

```
Input:  current date (today), stored last_studied_date
Logic:
  if last_studied_date == today  → do nothing (already counted)
  if last_studied_date == yesterday → streak = streak + 1
  else (any other date or empty)  → streak = 1   ← resets on missed day
Output: updated streak integer, persisted via _flush
```

**Edge cases handled:** First-ever use (empty string → treated as missed day → streak=1). Same-day multiple sessions (no double-count).

### 4.2 Daily Total Reset
**Location:** `_DashboardPageState._loadData()` — `dashboard_page.dart`

```
On every app launch:
  if last_studied_date != today → totalSecondsToday = 0
  else → totalSecondsToday = stored value
```

Resets automatically at the first app open after midnight.

### 4.3 Subject Uniqueness Validation
**Location:** `_DashboardPageState._addSubject()` — `dashboard_page.dart`

```
Input: trimmed text from TextField
Guard 1: if text.isEmpty → return (no-op)
Guard 2: if any subject matches text (case-insensitive) → show SnackBar, return
Action: add to list, clear field, save to prefs
```

### 4.4 Session State Machine
**Location:** `_DashboardPageState` — `dashboard_page.dart`

```
States: IDLE, RUNNING
Transitions:
  IDLE + startSession(X)        → RUNNING (subject=X, seconds=0)
  RUNNING + stopSession()       → IDLE (flush, clear activeSubject)
  RUNNING + startSession(Y≠X)   → flush X's data, then RUNNING (subject=Y)
  RUNNING + deleteSubject(X=active) → stopSession(flush=false), then delete
```

### 4.5 Storage Write Strategy
**Location:** `_startSession` (timer callback) + `_stopSession` — `dashboard_page.dart`

```
During session: write every 10 seconds (throttled)
  → prevents data loss of up to 10 seconds if app is force-closed
On stop:        write immediately (full flush)
On add subject: write subjects key only
On delete:      write subjects key only
```

### 4.6 Duration Formatting
**Location:** `_DashboardPageState._formatDuration()` — `dashboard_page.dart`

```
sec < 3600 → "M:SS"   e.g. "4:07"
sec ≥ 3600 → "Xh Ym"  e.g. "1h 23m"
```

### 4.7 "AI Tip" Logic
**Location:** `_DashboardPageState` state variable `aiTip` — `dashboard_page.dart`

**Important:** This is NOT AI. It is a hardcoded string reassigned at three points:
- App load / idle: `"Start a 25-minute focused study session 🚀"`
- Session start: `"Focus on $subject for better retention 🧠"`
- Session stop: `"Great job! Take a short break ☕"`

No ML model, no API, no inference engine found in codebase.

---

## SECTION 5 — DATA & STORAGE

### 5.1 Storage Layer

There is no database in this project. All persistence is via `shared_preferences` — a key-value store backed by platform-native mechanisms.

### 5.2 Data Schema (Logical)

```
Key: "subjects"
Type: String (JSON-encoded)
Value example: ["Mathematics", "Physics", "DSA"]
Access: read on load, write on add/delete subject

Key: "subject_time"
Type: String (JSON-encoded)
Value example: {"Mathematics": 1840, "Physics": 320}
Unit: seconds (integer)
Access: read on load, write every 10s during session + on stop

Key: "total_seconds_today"
Type: int
Value example: 3720
Unit: seconds
Access: read on load (reset if new day), write every 10s + on stop

Key: "streak"
Type: int
Value example: 7
Access: read on load, write on session start (if new day) + on stop

Key: "last_studied_date"
Type: String
Format: "YYYY-MM-DD"
Value example: "2026-06-07"
Access: read on load + streak check, write every 10s + on stop
```

### 5.3 Data Relationships

```
subjects[]  ←──name-key──►  subjectTime{}
    │                              │
    │                         value = cumulative seconds
    │
    └── activeSubject (String?) points to one element of subjects[]
```

There is no foreign key, UUID, or ID system. Subject names are the keys. Renaming a subject (not implemented) would orphan its time data — **not found as an issue in current code because rename is not implemented**.

---

## SECTION 6 — AUTHENTICATION & SECURITY

**Authentication:** Not found in codebase. No login, signup, user accounts, tokens, or sessions.

**Authorization:** Not found in codebase.

**Token/session handling:** Not found in codebase.

**Security observations (code-only):**

| Observation | Severity | Evidence |
|---|---|---|
| No input sanitization beyond trim + empty check | Low | `_addSubject()` — only `trim()` and length check |
| Subject names used directly as storage map keys | Low | `subjectTime[subject]` — subject name is the key |
| No data encryption on stored values | Informational | `shared_preferences` stores plaintext |
| No maximum subject name length enforced | Low | `_addSubject()` — no length limit found |

> All observations are from code only. None are exploitable in a local-only offline app with no network surface.

---

## SECTION 7 — FULL SYSTEM ARCHITECTURE

### 7.1 Layered View

```
┌──────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                    │
│                                                          │
│   WelcomePage (StatelessWidget)                          │
│   DashboardPage (StatefulWidget)                         │
│     └─ _DashboardPageState                               │
│         ├─ _glassCard()  widget builder                  │
│         ├─ _statItem()   widget builder                  │
│         └─ build() → full UI tree                        │
└────────────────────┬─────────────────────────────────────┘
                     │ setState() / async calls
┌────────────────────▼─────────────────────────────────────┐
│                  BUSINESS LOGIC LAYER                     │
│         (co-located inside _DashboardPageState)           │
│                                                          │
│   _startSession()   Session state machine + timer        │
│   _stopSession()    Flush + clear state                  │
│   _updateStreak()   Date comparison algorithm            │
│   _addSubject()     Validation + dedup                   │
│   _confirmDelete()  Dialog + active session guard        │
│   _formatDuration() Display formatting                   │
│   _todayLabel       Computed property                    │
└────────────────────┬─────────────────────────────────────┘
                     │ async read/write
┌────────────────────▼─────────────────────────────────────┐
│                   PERSISTENCE LAYER                       │
│                                                          │
│   _loadData()   Read all keys on init                    │
│   _flush()      Parallel write of all keys               │
│   _saveSubjects() Targeted write of subjects only        │
│                                                          │
│   shared_preferences (platform abstraction)              │
└────────────────────┬─────────────────────────────────────┘
                     │
┌────────────────────▼─────────────────────────────────────┐
│               PLATFORM STORAGE (OS-native)                │
│                                                          │
│   Android: SharedPreferences XML                         │
│   iOS:     NSUserDefaults .plist                         │
│   Web:     localStorage                                  │
│   Desktop: JSON file in app data directory               │
└──────────────────────────────────────────────────────────┘
```

### 7.2 Mermaid Architecture Diagram

```mermaid
graph TB
    subgraph Flutter App
        subgraph Presentation
            A[WelcomePage\nStatelessWidget]
            B[DashboardPage\nStatefulWidget]
        end

        subgraph BusinessLogic [Business Logic - co-located in _DashboardPageState]
            C[Session State Machine\nIDLE / RUNNING]
            D[Timer Engine\nTimer.periodic 1s]
            E[Streak Calculator\ndate comparison]
            F[Subject Manager\nadd / delete / dedup]
            G[Duration Formatter\nM:SS or Xh Ym]
        end

        subgraph State
            H[subjects: List]
            I[subjectTime: Map]
            J[sessionSeconds: int]
            K[streak: int]
            L[totalSecondsToday: int]
            M[activeSubject: String?]
            N[_isRunning: bool]
            O[_isLoading: bool]
        end

        subgraph Persistence
            P[_loadData\nread on init]
            Q[_flush\nwrite all keys]
            R[_saveSubjects\nwrite subjects only]
        end
    end

    subgraph Platform
        S[(shared_preferences\nAndroid / iOS / Web / Desktop)]
    end

    A -->|Navigator.push| B
    B --> C
    C --> D
    C --> E
    C --> F
    D --> State
    E --> State
    F --> State
    State --> Persistence
    P -->|init| S
    S -->|data| P
    Q -->|throttled + on-stop| S
    R -->|on add/delete| S
    B -->|setState| State
```

---

## SECTION 8 — HACKATHON SYSTEM DESIGN DOCUMENT

### 8.1 Project Overview

**Study Sprint** is a fully offline, cross-platform Flutter mobile application that enables students to manage subject-specific timed study sessions, track cumulative study time per subject, monitor daily totals, and build consistent study habits through streak tracking.

The entire application is self-contained — no server, no database, no login. All data lives on the user's device.

### 8.2 Architecture Summary

| Attribute | Value |
|---|---|
| Architecture style | Monolithic single-tier client app |
| State management | Flutter `setState` (reactive, widget-scoped) |
| Storage | `shared_preferences` (local key-value) |
| Screens | 2 (`WelcomePage`, `DashboardPage`) |
| Source files | 3 Dart files (main + 2 screens) |
| Lines of code | ~370 (application code only) |
| External dependencies | 2 runtime packages |
| Network calls | 0 |
| Authentication | None |

### 8.3 Core Components

| Component | Role | File |
|---|---|---|
| `StudySprintApp` | App root, MaterialApp config | `main.dart` |
| `WelcomePage` | Branding + navigation entry | `screen/welcome_page.dart` |
| `DashboardPage` | All features: timer, subjects, stats, persistence | `screen/dashboard_page.dart` |
| `shared_preferences` | Local persistence layer | Platform package |

### 8.4 Data Flow Summary

```
User Input → setState → UI rebuild
User Input → _startSession/_stopSession → Timer + setState + _flush → shared_preferences
App Launch → _loadData → shared_preferences → setState → UI
```

### 8.5 API Summary

**No external APIs present.** All data operations are local:

| Operation | Method | Storage |
|---|---|---|
| Load all data | `_loadData()` | `shared_preferences` read |
| Save all data | `_flush(prefs)` | `shared_preferences` write (parallel) |
| Save subjects only | `_saveSubjects()` | `shared_preferences` write |

### 8.6 Deployment

No deployment infrastructure found. The app is distributed as:
- Android: APK / AAB via `flutter build apk`
- iOS: IPA via `flutter build ios`
- Web: Static files via `flutter build web`
- Desktop: Native executables via platform-specific build commands

No CI/CD configuration found in repository.

### 8.7 Scalability

**Current:** Single device, single user, no sync. Data capacity bounded only by device storage (negligible — max a few KB of JSON).

**Scalability ceiling:** The current architecture does not scale beyond a single device by design. Multi-device sync, user accounts, or cloud backup would require a backend (not present).

---

## SECTION 9 — JUDGE EVALUATION

### 9.1 Scores (Based Strictly on Codebase)

| Dimension | Score /10 | Rationale |
|---|---|---|
| **Architecture Clarity** | 6/10 | Clear layer intent, but all logic co-located in one State class. No separation of concerns between UI, business logic, and persistence. |
| **Technical Depth** | 5/10 | Correct use of `Timer.periodic`, `shared_preferences`, `jsonEncode/Decode`, streak algorithm, and state machine. Limited by scope (2 screens, ~370 LoC). |
| **Scalability** | 3/10 | Local-only, single-user, no architecture to support growth. No provider, no service layer, no models. Technical plan exists in docs but is not implemented. |
| **Innovation** | 5/10 | Solid execution of a well-understood problem space. The "AI tip" is not AI. No novel algorithms or integrations found. |

**Total: 19/40**

### 9.2 Strengths (Code-Derived)

- **Race condition prevention:** `_updateStreak` receives the already-open `prefs` instance — avoids concurrent read/write on the same keys
- **Write throttling:** 10-second throttle during timer ticks prevents excessive disk I/O
- **State machine clarity:** `_isRunning` as single truth source, subject-switch flushes previous data before starting new session
- **Mounted check:** `if (!mounted) return` inside timer callback prevents setState on disposed widget
- **`Future.wait`** in `_flush` — all 5 keys written in parallel, not sequentially
- **Loading state:** `_isLoading` prevents rendering with empty data during async init
- **Duplicate guard:** Case-insensitive subject dedup with user feedback via `SnackBar`
- **Delete safety:** Confirmation dialog + auto-stops active session if active subject is deleted
- **Cross-platform:** Builds for Android, iOS, Web, Windows, Linux, macOS from same codebase

### 9.3 Weaknesses (Code-Derived)

- **All logic in one class:** `_DashboardPageState` is ~370 lines handling UI, business logic, and persistence simultaneously. No separation of concerns.
- **No data model:** Subjects are raw `String` values. No ID — subject name is the storage key, making rename or deduplication across stored data fragile.
- **Technical plan not implemented:** `TECHNICAL_PLAN.md` and `SPEC.md` describe a clean architecture with `models/`, `services/`, `providers/` — none of it exists in the actual codebase.
- **No tests for business logic:** `widget_test.dart` contains one smoke test only (`expect find.text('Study Sprint 📚')`). Streak algorithm, time tracking, and state machine have zero test coverage.
- **"AI Tip" is misleading:** Labelled with `Icons.auto_awesome` and called "AI Tip" in the UI but is three hardcoded strings. Could mislead evaluators if not clarified.
- **`main()` has no `WidgetsFlutterBinding.ensureInitialized()`:** Not currently a problem since no async work happens at app startup, but would cause a crash if any pre-`runApp` async call were added.
- **Subject time orphaned on rename:** No rename feature exists, but the name-as-key pattern means if names could be changed, time data would be lost.

### 9.4 How to Present This Effectively at a Hackathon

**Lead with the problem, not the code.** The spec and impact statement you have are strong — use them. Open with: *"Students don't know where their time goes. We built the simplest possible tool to show them."*

**Demo the state machine visually.** Live demo: add 3 subjects, start one, show the green active border, switch subjects (show the auto-flush), stop, reopen the app. The persistence is your most technically credible feature — make the judge watch data survive an app restart.

**Address the "AI Tip" proactively.** Rename it "Smart Tip" or "Focus Tip" in the UI before presenting. Calling it AI when it isn't is a credibility risk with technical judges.

**Highlight the engineering decisions, not just the features:**
- Why `Future.wait` for parallel writes
- Why the streak takes the prefs instance instead of calling `getInstance()` again
- The `flush: false` parameter on `_stopSession` to prevent double-write on delete

**Be honest about the architecture gap.** If asked about scalability, point to `TECHNICAL_PLAN.md` and say: *"We have a clean architecture migration path planned — here's step 1 we'd do next."* Judges respect honesty + a credible roadmap over overclaiming.

**Quantify impact where possible.** From the impact statement: *"A student who studies 45 minutes across 3 subjects now has exact per-subject data — not a vague memory of 'I studied a lot'."* Concrete beats abstract.
