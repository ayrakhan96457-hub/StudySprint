# Tasks: Study Sprint

## Overview
Implementation tasks derived from the requirements and design documents. Each task maps to one or more acceptance criteria and references the exact files involved.

---

- [x] 1. Project scaffold and entry point
  - Create Flutter project `studysprint` with `flutter create`
  - Configure `pubspec.yaml`: add `shared_preferences ^2.2.3`, `cupertino_icons ^1.0.8`
  - Set up `lib/main.dart`: `StudySprintApp` root widget, `MaterialApp`, `debugShowCheckedModeBanner: false`
  - Set home to `WelcomePage`
  - **Files:** `pubspec.yaml`, `lib/main.dart`
  - **Requirement refs:** N/A (scaffold)

- [x] 2. Welcome screen
  - Create `lib/screen/welcome_page.dart` as `StatelessWidget`
  - Implement blue-to-purple `LinearGradient` background container
  - Add `Icons.menu_book` (size 90), app title "Study Sprint 📚", tagline "Focus. Learn. Improve."
  - Add "Get Started" `ElevatedButton` that navigates to `DashboardPage` via `Navigator.push`
  - **Files:** `lib/screen/welcome_page.dart`
  - **Requirement refs:** 1.1, 1.2, 1.3

- [x] 3. Dashboard page scaffold and loading state
  - Create `lib/screen/dashboard_page.dart` as `StatefulWidget`
  - Declare state variables: `subjects`, `subjectTime`, `activeSubject`, `sessionSeconds`, `streak`, `totalSecondsToday`, `_isRunning`, `_isLoading`, `aiTip`
  - Implement `initState` → `_loadData()` async call
  - Implement `dispose()` to cancel timer and dispose `TextEditingController`
  - Show `CircularProgressIndicator` while `_isLoading == true`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 8.1, 8.2

- [x] 4. Data persistence — load
  - Implement `_loadData()`:
    - Call `SharedPreferences.getInstance()`
    - Read and `jsonDecode` `subjects` key → `List<String>`
    - Read and `jsonDecode` `subject_time` key → `Map<String, int>`
    - Read `total_seconds_today` int; reset to 0 if `last_studied_date != today`
    - Read `streak` int
    - Call `setState` with all loaded values and set `_isLoading = false`
    - Guard with `if (mounted)` before `setState`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 7.1, 7.2, 4.4, 8.2

- [x] 5. Data persistence — write
  - Implement `_flush(SharedPreferences prefs)`:
    - Use `Future.wait([...])` to write all 5 keys in parallel
    - Keys: `subjects` (JSON), `subject_time` (JSON), `total_seconds_today` (int), `streak` (int), `last_studied_date` (YYYY-MM-DD string)
  - Implement `_saveSubjects()`: targeted write of `subjects` key only
  - Implement `_todayString()` and `_dateString(DateTime)` helpers
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 7.3, 7.4, 7.5

- [x] 6. Subject manager — add
  - Implement `_addSubject()`:
    - Trim controller text; return if empty
    - Case-insensitive duplicate check; show `SnackBar` if duplicate found
    - `setState` to append to `subjects`, clear controller
    - Call `_saveSubjects()`
  - Wire `TextField.onSubmitted` and `ElevatedButton.onPressed` to `_addSubject`
  - Add empty-state message when `subjects.isEmpty`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 2.1, 2.2, 2.3, 2.4, 2.9

- [x] 7. Subject manager — delete
  - Implement `_confirmDeleteSubject(int index)`:
    - Show `AlertDialog` with subject name and confirm/cancel actions
    - On cancel: return without action
    - On confirm: if subject is active and `_isRunning`, call `_stopSession(flush: false)`
    - `setState` to remove subject at index
    - Call `_saveSubjects()`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 2.5, 2.6, 2.7, 2.8

- [x] 8. Session timer — start
  - Implement `_startSession(String subject)`:
    - If `_isRunning && activeSubject != subject`: cancel timer, `_flush(prefs)` to save previous subject's data
    - Call `_updateStreak(prefs)`
    - `setState`: set `activeSubject`, reset `sessionSeconds = 0`, set `_isRunning = true`, update `aiTip`
    - Start `Timer.periodic(Duration(seconds: 1))`:
      - `setState`: increment `sessionSeconds`, `totalSecondsToday`, `subjectTime[subject]`
      - Every 10 seconds: `SharedPreferences.getInstance().then((p) => _flush(p))`
      - Guard with `if (!mounted) return`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 3.1, 3.2, 3.5, 7.3

- [x] 9. Session timer — stop
  - Implement `_stopSession({bool flush = true})`:
    - Cancel and null the timer
    - `setState`: `_isRunning = false`, `activeSubject = null`, `sessionSeconds = 0`, update `aiTip`
    - If `flush == true`: call `_flush(prefs)` immediately
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 3.4, 7.4

- [x] 10. Streak tracking
  - Implement `_updateStreak(SharedPreferences prefs)`:
    - Read `last_studied_date` from the passed `prefs` instance
    - Compare to today and yesterday strings
    - `setState` to increment or reset streak as per algorithm
    - Return early if already counted today
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 5.1, 5.2, 5.3, 5.4

- [x] 11. Duration formatting helpers
  - Implement `_formatDuration(int sec)`:
    - Under 3600s: return `"M:SS"`
    - 3600s or more: return `"Xh Ym"`
  - Implement `_todayLabel` getter:
    - Under 60s: return `"Xs"`
    - 60s or more: return `"X min"`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 3.2, 3.3, 4.2, 4.3

- [x] 12. Dashboard UI — stats panel
  - Implement `_statItem(String emoji, String value, String label)` helper widget
  - Build stats row: streak (🔥), today total (⏱), subject count (📚)
  - Wrap in `_glassCard()`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 4.1, 4.2, 4.3

- [x] 13. Dashboard UI — AI tip card
  - Implement `_glassCard(Widget child)` helper:
    - `Colors.white.withValues(alpha: 0.9)` background
    - `BorderRadius.circular(16)`
  - Build tip card: `Icons.auto_awesome` + `aiTip` text
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 6.1, 6.2, 6.3

- [x] 14. Dashboard UI — active session card
  - Conditionally render session card when `_isRunning && activeSubject != null`
  - Show: green live dot, subject name, `_formatDuration(sessionSeconds)` with `FontFeature.tabularFigures()`, red Stop button
  - Wire Stop button to `_stopSession()`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 3.6, 3.4

- [x] 15. Dashboard UI — subject list
  - Build `ListView.builder` over `subjects`
  - Each `Card` shows:
    - `CircleAvatar` with first letter of subject name
    - Subject name (bold)
    - Subtitle: "Session running…" if active, else `_formatDuration(timeSpent)` or "No sessions yet"
    - Green `BorderSide` if active subject
    - Delete icon button wired to `_confirmDeleteSubject`
  - `onTap` wired to `_startSession`
  - **Files:** `lib/screen/dashboard_page.dart`
  - **Requirement refs:** 3.7, 2.5

- [x] 16. Widget smoke test
  - Verify `widget_test.dart` contains a test that pumps `StudySprintApp` and finds the text "Study Sprint 📚"
  - **Files:** `test/widget_test.dart`
  - **Requirement refs:** 1.1
