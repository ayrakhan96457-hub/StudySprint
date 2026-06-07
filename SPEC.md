# Study Sprint — Project Specification

**Document Version:** 1.0  
**Date:** June 2026  
**Status:** Active Development  

---

## 1. Problem Statement

Students at all levels — high school, undergraduate, and self-learners — consistently struggle with three core issues when studying:

1. **Poor focus** — distractions from phones, social media, and environment make it difficult to sustain meaningful attention on a single subject.
2. **No visibility into time** — students rarely know how long they actually studied versus how long they sat at a desk. Without data, it's impossible to improve.
3. **Inconsistency** — without accountability or habit-forming feedback, study sessions are sporadic. Momentum is easily lost after a single missed day.

Existing solutions are either too complex (full productivity suites like Notion or Todoist), too generic (basic phone timers), or not built around the student's mental model of "I need to study this subject right now."

**Study Sprint** addresses this gap with a lightweight, purpose-built mobile app that removes friction, surfaces the right data at the right time, and builds consistent study habits through simple gamification.

---

## 2. Goals

| Goal | Description |
|---|---|
| Reduce friction | A student should be able to start a timed study session in under 5 seconds |
| Build consistency | Streak tracking motivates daily return to the app |
| Surface useful data | Show time per subject and daily totals without requiring manual logging |
| Stay lightweight | No account required, no cloud sync — works fully offline |

---

## 3. Target User Persona

### Primary Persona — "The Overwhelmed Student"

| Attribute | Detail |
|---|---|
| **Name** | Aryan / Priya (composite) |
| **Age** | 16–24 |
| **Context** | High school senior or undergraduate student |
| **Devices** | Android or iOS smartphone, occasionally a laptop |
| **Study habits** | Studies in 20–60 minute bursts, often loses track of time, has 3–6 active subjects |
| **Pain points** | Doesn't know where study time goes, loses streak motivation easily, complex apps feel like more work |
| **Goal** | Get through exam prep without burning out, feel a sense of daily progress |
| **Behavior** | Opens the app before sitting down to study, wants a one-tap start |

### Secondary Persona — "The Self-Learner"

| Attribute | Detail |
|---|---|
| **Age** | 22–35 |
| **Context** | Professional learning new skills (coding, language, certifications) |
| **Pain points** | Wants to track hours per topic across multiple ongoing learning goals |
| **Goal** | Log consistent daily hours, build a learning habit |

---

## 4. Core Features

### 4.1 Subject Manager
- Users add named subjects (e.g., "Mathematics", "Physics", "DSA")
- Subjects persist across app restarts via local storage
- Any subject can be deleted; associated time data is retained in storage
- Subject list is displayed as scrollable cards

### 4.2 Study Session Timer
- Tapping a subject starts a live stopwatch for that subject
- Timer displays elapsed time in `m:ss` format in real time
- Only one active session at a time
- Stopping a session flushes all data to storage immediately
- Per-subject cumulative time is shown as a subtitle under each subject card

### 4.3 Daily Stats Panel
- Displays total minutes studied today (resets at midnight)
- Shows current subject count
- Shows the active streak in days

### 4.4 Streak Tracking
- Increments streak by 1 each new calendar day a session is started
- Resets to 1 if a day is skipped
- Persisted locally; survives app restarts

### 4.5 Contextual Tips
- Displays a short motivational or focus tip
- Tip updates based on session state:
  - Idle → "Start a 25-minute focused study session 🚀"
  - Session started → "Focus on [subject] for better retention 🧠"
  - Session stopped → "Great job! Take a short break ☕"

---

## 5. Non-Functional Requirements

| Requirement | Target |
|---|---|
| App launch to usable state | < 2 seconds on mid-range Android |
| Storage writes | Throttled to every 10 seconds during active session; immediate on stop |
| Offline support | 100% — no network dependency |
| Minimum Flutter SDK | 3.11.0 |
| Platforms | Android (primary), iOS, Web |
| Accessibility | Material Design defaults; sufficient color contrast on gradient backgrounds |

---

## 6. Data Model

### Stored via `shared_preferences`

| Key | Type | Description |
|---|---|---|
| `subjects` | `String` (JSON array) | Ordered list of subject names |
| `subject_time` | `String` (JSON map) | Seconds studied per subject name |
| `total_seconds_today` | `int` | Accumulated seconds for the current calendar day |
| `streak` | `int` | Current consecutive day streak |
| `last_studied_date` | `String` | ISO date `YYYY-MM-DD` of last session |

---

## 7. Screen Flow

```
WelcomePage
    │
    └─► [Get Started] ──► DashboardPage
                              ├── View stats and tip
                              ├── Add / delete subjects
                              └── Tap subject ──► Active session timer
                                                      └── [Stop] ──► DashboardPage (updated stats)
```

---

## 8. Tech Stack

| Layer | Choice | Reason |
|---|---|---|
| Framework | Flutter 3.x | Cross-platform, fast UI, single codebase |
| Language | Dart | Flutter-native, strong typing |
| Local storage | `shared_preferences ^2.2.3` | Simple key-value persistence, no setup required |
| State management | `setState` | Sufficient for current single-screen complexity |
| Timers | `dart:async` `Timer.periodic` | Built-in, no external dependency |
| UI system | Material Design 3 | Consistent, accessible, well-documented |

---

## 9. Planned Enhancements

| Priority | Feature | Notes |
|---|---|---|
| High | Pomodoro mode | 25-min focus / 5-min break auto-cycling |
| High | Session history | Log past sessions with date and duration |
| Medium | Weekly bar chart | Visualize study hours per day using `fl_chart` |
| Medium | Push notifications | Daily reminder to maintain streak |
| Low | Dark mode | System-aware theme switching |
| Low | Subject-level notes | Quick text notes attached to each subject |

---

## 10. Out of Scope (v1.0)

- Cloud sync or user accounts
- Social / sharing features
- AI-generated study plans
- Calendar integration
- Paid / premium tier
