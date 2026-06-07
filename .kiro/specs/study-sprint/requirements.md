# Requirements: Study Sprint

## Overview
Study Sprint is a student productivity mobile app built with Flutter. It helps students manage focused study sessions by subject, track cumulative study time, maintain daily streaks, and stay motivated — all fully offline with no account required.

## Requirements

### 1 — Welcome Screen
**User Story:** As a student, I want a clean landing screen so that I understand the app's purpose before entering the dashboard.

#### Acceptance Criteria
- 1.1 GIVEN the app is launched WHEN the welcome screen renders THEN it displays the app name "Study Sprint", a tagline "Focus. Learn. Improve.", and a book icon
- 1.2 GIVEN the welcome screen is visible WHEN the user taps "Get Started" THEN the app navigates to the Dashboard
- 1.3 GIVEN the welcome screen renders THEN it uses a blue-to-purple gradient background with white text

### 2 — Subject Manager
**User Story:** As a student, I want to add and remove subjects so that I can organise my study sessions around my actual curriculum.

#### Acceptance Criteria
- 2.1 GIVEN the dashboard is loaded WHEN the user types a subject name and taps "Add" THEN the subject appears in the subject list
- 2.2 GIVEN the dashboard is loaded WHEN the user presses Enter on the keyboard after typing THEN the subject is added (same as tapping Add)
- 2.3 GIVEN the user types a subject name WHEN the name already exists (case-insensitive) THEN a SnackBar is shown and the duplicate is not added
- 2.4 GIVEN the user types nothing WHEN they tap "Add" THEN nothing happens
- 2.5 GIVEN a subject exists WHEN the user taps the delete icon THEN a confirmation dialog appears asking to confirm removal
- 2.6 GIVEN the confirmation dialog is shown WHEN the user confirms THEN the subject is removed from the list and persisted
- 2.7 GIVEN the confirmation dialog is shown WHEN the user cancels THEN nothing changes
- 2.8 GIVEN the subject being deleted is currently active in a session WHEN the user confirms deletion THEN the session is stopped before removal
- 2.9 GIVEN no subjects have been added WHEN the subject list area renders THEN an empty-state message is shown

### 3 — Study Session Timer
**User Story:** As a student, I want to start and stop timed study sessions per subject so that I can track exactly how long I study each topic.

#### Acceptance Criteria
- 3.1 GIVEN a subject exists WHEN the user taps it THEN a live session timer starts for that subject
- 3.2 GIVEN a session is running WHEN the timer ticks THEN the elapsed time updates every second and displays in M:SS format
- 3.3 GIVEN elapsed time reaches 60 minutes or more WHEN displayed THEN the format switches to Xh Ym
- 3.4 GIVEN a session is running WHEN the user taps "Stop Session" THEN the timer stops, the session card disappears, and all data is persisted immediately
- 3.5 GIVEN a session is running for subject A WHEN the user taps subject B THEN subject A's time is flushed to storage and a new session for subject B starts immediately
- 3.6 GIVEN a session is running WHEN the active subject card renders THEN it shows a green live indicator dot, the subject name, the elapsed time, and a red Stop button
- 3.7 GIVEN a session is running WHEN the subject card in the list renders THEN it shows a green border and subtitle "Session running…"

### 4 — Daily Stats Panel
**User Story:** As a student, I want to see my daily stats at a glance so that I can measure my progress each day.

#### Acceptance Criteria
- 4.1 GIVEN the dashboard loads WHEN stats render THEN streak (days), today's total study time, and subject count are displayed
- 4.2 GIVEN total study time is under 60 seconds WHEN displayed THEN the format is "Xs" (e.g. "47s")
- 4.3 GIVEN total study time is 60 seconds or more WHEN displayed THEN the format is "X min"
- 4.4 GIVEN the app is opened on a new calendar day WHEN data loads THEN the daily total resets to zero automatically

### 5 — Streak Tracking
**User Story:** As a student, I want to see a consecutive-day streak so that I am motivated to study every day.

#### Acceptance Criteria
- 5.1 GIVEN a session is started on a new calendar day WHEN the streak is updated THEN the streak increments by 1
- 5.2 GIVEN a session is started WHEN the last studied date was not yesterday AND not today THEN the streak resets to 1
- 5.3 GIVEN a session is started WHEN today was already counted THEN the streak does not increment again
- 5.4 GIVEN it is the first ever session WHEN the streak is calculated THEN the streak is set to 1

### 6 — Contextual Tips
**User Story:** As a student, I want to see a motivational tip that reflects my current state so that I stay focused during sessions.

#### Acceptance Criteria
- 6.1 GIVEN the app is in idle state WHEN the tip renders THEN it shows "Start a 25-minute focused study session 🚀"
- 6.2 GIVEN a session starts WHEN the tip updates THEN it shows "Focus on [subject name] for better retention 🧠"
- 6.3 GIVEN a session stops WHEN the tip updates THEN it shows "Great job! Take a short break ☕"

### 7 — Data Persistence
**User Story:** As a student, I want my subjects and study time to survive app restarts so that I never lose my progress.

#### Acceptance Criteria
- 7.1 GIVEN subjects are added WHEN the app is closed and reopened THEN all subjects appear in the list
- 7.2 GIVEN study time is logged WHEN the app is closed and reopened THEN each subject shows its correct cumulative study time
- 7.3 GIVEN a session is running WHEN 10 seconds elapse THEN data is written to storage (throttled persistence)
- 7.4 GIVEN a session stops WHEN the stop action completes THEN all data is immediately flushed to storage
- 7.5 GIVEN data is written THEN subjects and subject_time are JSON-encoded, streak and total are stored as integers, and last_studied_date is stored as YYYY-MM-DD

### 8 — Loading State
**User Story:** As a student, I want the app to show a loading indicator while data is being read so that I don't see a blank or incorrect screen on startup.

#### Acceptance Criteria
- 8.1 GIVEN the dashboard is initialising WHEN storage data is being read THEN a circular progress indicator is shown
- 8.2 GIVEN data loading completes WHEN the widget is still mounted THEN the progress indicator is replaced with the full dashboard UI
