# Design: Study Sprint

## Overview

Study Sprint is a single-tier, fully offline Flutter mobile application. All business logic and UI live in a flat two-screen structure. There is no backend, no authentication, and no network dependency. Persistence is handled entirely through `shared_preferences`.

This document describes the system design as implemented.

---

## Architecture

### System Classification
- **Type:** Monolithic single-tier client application
- **Pattern:** Flutter Widget-first with co-located business logic
- **State management:** Flutter `setState` (widget-scoped reactive state)
- **Storage:** `shared_preferences` (local key-value, platform-native)

### Layer Diagram

```
┌──────────────────────────────────────────────┐
│              PRESENTATION LAYER               │
│   WelcomePage (StatelessWidget)               │
│   DashboardPage (StatefulWidget)              │
│     └─ inline widgets: glassCard, statItem   │
└──────────────────┬───────────────────────────┘
                   │ setState / async calls
┌──────────────────▼───────────────────────────┐
│           BUSINESS LOGIC LAYER                │
│   (co-located in _DashboardPageState)         │
│   Session state machine                       │
│   Streak calculator                           │
│   Subject manager (add / delete / dedup)      │
│   Duration formatter                          │
│   Daily reset logic                           │
└──────────────────┬───────────────────────────┘
                   │ async read / write
┌──────────────────▼───────────────────────────┐
│            PERSISTENCE LAYER                  │
│   _loadData()   — read all keys on init       │
│   _flush()      — parallel write all keys     │
│   _saveSubjects() — targeted write            │
│   shared_preferences package                  │
└──────────────────┬───────────────────────────┘
                   │
┌──────────────────▼───────────────────────────┐
│          PLATFORM STORAGE (OS-native)         │
│   Android: SharedPreferences XML              │
│   iOS:     NSUserDefaults .plist              │
│   Web:     localStorage                       │
│   Desktop: JSON in app data directory         │
└──────────────────────────────────────────────┘
```

---

## Screen Flow

```
WelcomePage
    │
    └─► [Get Started] ──► DashboardPage
                              ├── Stats panel (streak / today / subjects)
                              ├── AI Tip card
                              ├── Active session card (conditional)
                              ├── Add subject row
                              └── Subject list (scrollable)
                                      └── Tap subject ──► Session starts
                                      └── Tap stop    ──► Session ends
```

---

## Component Design

### `StudySprintApp` (`lib/main.dart`)
- Root `StatelessWidget`
- Configures `MaterialApp` with `debugShowCheckedModeBanner: false`
- Sets `WelcomePage` as home
- No async initialisation at app root level

### `WelcomePage` (`lib/screen/welcome_page.dart`)
- `StatelessWidget` — pure UI, no state
- Blue-to-purple `LinearGradient` background
- `Navigator.push` + `MaterialPageRoute` to `DashboardPage`
- No business logic

### `DashboardPage` + `_DashboardPageState` (`lib/screen/dashboard_page.dart`)
- `StatefulWidget` — owns all application state
- Initialises via `initState` → `_loadData()`
- Disposes timer and text controller in `dispose()`

---

## Session State Machine

```
        ┌─────────────────────────────────────┐
        │              IDLE                    │
        │  _isRunning = false                  │
        │  activeSubject = null                │
        └───────────────┬─────────────────────┘
                        │ startSession(X)
                        ▼
        ┌─────────────────────────────────────┐
        │             RUNNING                  │
        │  _isRunning = true                   │
        │  activeSubject = X                   │
        │  Timer.periodic(1s) active           │
        └───┬─────────────────────────────┬───┘
            │ stopSession()               │ startSession(Y ≠ X)
            ▼                             ▼
          IDLE                    flush X → RUNNING(Y)
```

---

## Data Model

### Storage Keys (`shared_preferences`)

| Key | Type | Format | Description |
|---|---|---|---|
| `subjects` | String | JSON array | Ordered list of subject name strings |
| `subject_time` | String | JSON object | Map of subject name → cumulative seconds |
| `total_seconds_today` | int | integer | Seconds studied on the current calendar day |
| `streak` | int | integer | Consecutive days with at least one session |
| `last_studied_date` | String | `YYYY-MM-DD` | Date of most recent session start |

### Data Relationships

```
subjects: ["Mathematics", "Physics", "DSA"]
               │
               └─ name is the key in subjectTime{}
               
subjectTime: { "Mathematics": 1840, "Physics": 320 }
                                │
                                └─ value = cumulative seconds (integer)

activeSubject: "Physics"   ← points to one element of subjects[]
```

---

## Persistence Strategy

| Trigger | Operation | Keys written |
|---|---|---|
| App launch | `_loadData()` | Read all 5 keys |
| Add subject | `_saveSubjects()` | `subjects` only |
| Delete subject | `_saveSubjects()` | `subjects` only |
| Every 10s during session | `_flush(prefs)` | All 5 keys |
| Session stop | `_flush(prefs)` | All 5 keys |
| Subject switch | `_flush(prefs)` then new session | All 5 keys |

`_flush()` uses `Future.wait([...])` to write all keys in parallel.

---

## Streak Algorithm

```
Input: today (YYYY-MM-DD), lastDate (stored), yesterday (today - 1 day)

if lastDate == today   → no-op (already counted today)
if lastDate == yesterday → streak = streak + 1
else                   → streak = 1   (first use or missed day)
```

Called once per `_startSession()` with the already-open `prefs` instance to prevent concurrent read/write race.

---

## UI Design

### Gradient Theme
- Background: `LinearGradient([0xFF4A90E2, 0xFF9013FE])` — blue to purple
- Cards: `Colors.white.withValues(alpha: 0.9)` — glassmorphism effect
- Active session card: green border `BorderSide(color: Colors.green, width: 2)`

### Colour States
| State | Colour |
|---|---|
| Active subject avatar | `Colors.green.shade100` / `Colors.green.shade800` |
| Inactive subject avatar | `Colors.blue.shade50` / `Colors.blue.shade800` |
| Stop button | `Colors.red.shade400` |
| Tip icon | `Colors.purple` |

### Duration Display
- Under 1 hour: `M:SS` with tabular figures (`FontFeature.tabularFigures()`)
- 1 hour or more: `Xh Ym`
- Today total under 60s: `Xs`
- Today total 60s or more: `X min`

---

## Dependency Decisions

| Package | Version | Reason for choice |
|---|---|---|
| `shared_preferences` | ^2.2.3 | Zero-config local persistence; no schema, no migrations needed for key-value data at this scale |
| `cupertino_icons` | ^1.0.8 | Flutter standard — iOS icon set included for cross-platform consistency |

**Deliberately excluded:**
- `provider` / `riverpod` — `setState` is sufficient for a single-screen stateful widget at current complexity
- Any database package — relational structure not needed; flat key-value maps the data perfectly
- Any network package — app is designed to be fully offline

---

## Security Considerations

- No network surface — zero remote attack vectors
- No authentication — local personal data only
- `shared_preferences` stores plaintext — acceptable for non-sensitive study habit data
- Input validation: subject names are trimmed, empty-checked, and case-insensitive deduped

---

## Known Limitations

| Limitation | Impact | Mitigation path |
|---|---|---|
| Subject name is storage key | Renaming a subject would orphan its time data | Add UUID-based model |
| No subject name length limit | Edge case: very long names break card layout | Add `maxLength` to TextField |
| `main()` lacks `WidgetsFlutterBinding.ensureInitialized()` | Would crash if pre-runApp async work is added | Add before any async init |
| All logic co-located in one State class | Harder to test and extend | Migrate to services + provider layer per TECHNICAL_PLAN.md |
