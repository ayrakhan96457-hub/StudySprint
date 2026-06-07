import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // ── Storage keys ──────────────────────────────────────────────────────────
  static const _keySubjects = 'subjects';
  static const _keySubjectTime = 'subject_time';
  static const _keyTotalToday = 'total_seconds_today';
  static const _keyStreak = 'streak';
  static const _keyLastStudiedDate = 'last_studied_date';

  // ── Session state machine ─────────────────────────────────────────────────
  //  IDLE  ──[startSession]──►  RUNNING
  //  RUNNING ──[stopSession]──►  IDLE
  //  RUNNING ──[startSession(other)]──► RUNNING  (flushes previous first)
  bool _isRunning = false;

  // ── UI state ──────────────────────────────────────────────────────────────
  bool _isLoading = true;

  List<String> subjects = [];
  Map<String, int> subjectTime = {};
  String? activeSubject;
  int sessionSeconds = 0; // elapsed time for current session only
  int streak = 0;
  int totalSecondsToday = 0;
  String aiTip = "Start a 25-minute focused study session 🚀";

  Timer? _timer;
  final TextEditingController _controller = TextEditingController();

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayString();
    final lastDate = prefs.getString(_keyLastStudiedDate) ?? '';

    // Decode subjects
    final subjectsJson = prefs.getString(_keySubjects);
    final loadedSubjects = subjectsJson != null
        ? List<String>.from(jsonDecode(subjectsJson) as List)
        : <String>[];

    // Decode per-subject time
    final timeJson = prefs.getString(_keySubjectTime);
    final loadedTime = timeJson != null
        ? Map<String, int>.from(
            (jsonDecode(timeJson) as Map).map(
              (k, v) => MapEntry(k as String, v as int),
            ),
          )
        : <String, int>{};

    // Reset daily total on a new calendar day
    final savedTotal = lastDate == today
        ? (prefs.getInt(_keyTotalToday) ?? 0)
        : 0;

    if (mounted) {
      setState(() {
        subjects = loadedSubjects;
        subjectTime = loadedTime;
        totalSecondsToday = savedTotal;
        streak = prefs.getInt(_keyStreak) ?? 0;
        _isLoading = false;
      });
    }
  }

  /// Single write — always pass the current prefs instance to avoid races.
  Future<void> _flush(SharedPreferences prefs) async {
    await Future.wait([
      prefs.setString(_keySubjects, jsonEncode(subjects)),
      prefs.setString(_keySubjectTime, jsonEncode(subjectTime)),
      prefs.setInt(_keyTotalToday, totalSecondsToday),
      prefs.setInt(_keyStreak, streak),
      prefs.setString(_keyLastStudiedDate, _todayString()),
    ]);
  }

  Future<void> _saveSubjects() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySubjects, jsonEncode(subjects));
  }

  // ── Streak ────────────────────────────────────────────────────────────────

  /// Increments streak if this is the first session of a new day.
  /// Must be called with a live prefs instance to avoid a concurrent read race.
  void _updateStreak(SharedPreferences prefs) {
    final today = _todayString();
    final lastDate = prefs.getString(_keyLastStudiedDate) ?? '';

    if (lastDate == today) return; // already counted today

    final yesterday = _dateString(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    setState(() {
      streak = (lastDate == yesterday) ? streak + 1 : 1;
    });
  }

  // ── Subject actions ───────────────────────────────────────────────────────

  void _addSubject() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // Prevent duplicate names (case-insensitive)
    if (subjects.any((s) => s.toLowerCase() == text.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"$text" is already in your list.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => subjects.add(text));
    _controller.clear();
    _saveSubjects();
  }

  Future<void> _confirmDeleteSubject(int index) async {
    final name = subjects[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Subject'),
        content: Text('Remove "$name"? Its recorded study time will be kept.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Stop session if the deleted subject is currently active
    if (activeSubject == name && _isRunning) {
      _stopSession(flush: false);
    }

    setState(() => subjects.removeAt(index));
    await _saveSubjects();
  }

  // ── Session actions ───────────────────────────────────────────────────────

  Future<void> _startSession(String subject) async {
    final prefs = await SharedPreferences.getInstance();

    // If already running a different subject, flush its time first
    if (_isRunning && activeSubject != null && activeSubject != subject) {
      _timer?.cancel();
      await _flush(prefs);
    }

    _updateStreak(prefs);

    setState(() {
      activeSubject = subject;
      sessionSeconds = 0;
      _isRunning = true;
      aiTip = "Focus on $subject for better retention 🧠";
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        sessionSeconds++;
        totalSecondsToday++;
        subjectTime[subject] = (subjectTime[subject] ?? 0) + 1;
      });

      // Throttled write — every 10 seconds during session
      if (sessionSeconds % 10 == 0) {
        SharedPreferences.getInstance().then((p) => _flush(p));
      }
    });
  }

  /// Stops the active session. Set [flush] to false only when immediately
  /// followed by another flush (e.g., subject deletion).
  Future<void> _stopSession({bool flush = true}) async {
    _timer?.cancel();
    _timer = null;

    setState(() {
      _isRunning = false;
      activeSubject = null;
      sessionSeconds = 0;
      aiTip = "Great job! Take a short break ☕";
    });

    if (flush) {
      final prefs = await SharedPreferences.getInstance();
      await _flush(prefs);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _todayString() => _dateString(DateTime.now());

  String _dateString(DateTime d) =>
      '${d.year}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Formats seconds as `Xh Ym` for long durations, `M:SS` for short ones.
  String _formatDuration(int sec) {
    if (sec >= 3600) {
      final h = sec ~/ 3600;
      final m = (sec % 3600) ~/ 60;
      return '${h}h ${m}m';
    }
    final m = sec ~/ 60;
    final s = sec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Human-readable today total: shows seconds when under a minute.
  String get _todayLabel {
    if (totalSecondsToday < 60) return '${totalSecondsToday}s';
    final m = totalSecondsToday ~/ 60;
    return '${m} min';
  }

  // ── Reusable widgets ──────────────────────────────────────────────────────

  Widget _glassCard(Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4A90E2), Color(0xFF9013FE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header ────────────────────────────────────────────
                      const Text(
                        "Study Sprint 🚀",
                        style: TextStyle(
                          fontSize: 30,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 15),

                      // ── AI Tip ────────────────────────────────────────────
                      _glassCard(
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: Colors.purple,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                aiTip,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Stats ─────────────────────────────────────────────
                      _glassCard(
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _statItem("🔥", "$streak", "day streak"),
                            _statItem("⏱", _todayLabel, "today"),
                            _statItem("📚", "${subjects.length}", "subjects"),
                          ],
                        ),
                      ),

                      // ── Active Session ────────────────────────────────────
                      if (_isRunning && activeSubject != null)
                        _glassCard(
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.circle,
                                    color: Colors.green,
                                    size: 10,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Studying: $activeSubject",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _formatDuration(sessionSeconds),
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: _stopSession,
                                icon: const Icon(Icons.stop_circle_outlined),
                                label: const Text("Stop Session"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade400,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // ── Add Subject ───────────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText: "Add subject…",
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                              onSubmitted: (_) => _addSubject(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: _addSubject,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                            ),
                            child: const Text("Add"),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        "Tap a subject to start studying",
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),

                      const SizedBox(height: 8),

                      // ── Subject List ──────────────────────────────────────
                      Expanded(
                        child: subjects.isEmpty
                            ? const Center(
                                child: Text(
                                  "No subjects yet.\nAdd one above to get started.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: subjects.length,
                                itemBuilder: (context, index) {
                                  final subject = subjects[index];
                                  final timeSpent = subjectTime[subject] ?? 0;
                                  final isActive =
                                      activeSubject == subject && _isRunning;

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: isActive
                                          ? const BorderSide(
                                              color: Colors.green,
                                              width: 2,
                                            )
                                          : BorderSide.none,
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isActive
                                            ? Colors.green.shade100
                                            : Colors.blue.shade50,
                                        child: Text(
                                          subject[0].toUpperCase(),
                                          style: TextStyle(
                                            color: isActive
                                                ? Colors.green.shade800
                                                : Colors.blue.shade800,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        subject,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        isActive
                                            ? "Session running…"
                                            : timeSpent > 0
                                            ? "Total: ${_formatDuration(timeSpent)}"
                                            : "No sessions yet",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isActive
                                              ? Colors.green
                                              : Colors.grey,
                                        ),
                                      ),
                                      onTap: () => _startSession(subject),
                                      trailing: IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                        tooltip: "Remove subject",
                                        onPressed: () =>
                                            _confirmDeleteSubject(index),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _statItem(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
