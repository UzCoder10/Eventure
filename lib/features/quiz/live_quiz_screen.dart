import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';

class LiveQuizScreen extends StatefulWidget {
  final String eventId;
  const LiveQuizScreen({super.key, required this.eventId});

  @override
  State<LiveQuizScreen> createState() => _LiveQuizScreenState();
}

class _LiveQuizScreenState extends State<LiveQuizScreen> with TickerProviderStateMixin {
  List<Map<String, dynamic>> _questions = [];
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOption;
  bool _answered = false;
  bool _quizFinished = false;
  bool _isLoading = true;
  bool _waitingForNext = false;
  late Stopwatch _stopwatch;
  int _secondsPerQuestion = 15;

  Timer? _timer;
  final ValueNotifier<double> _progressNotifier = ValueNotifier<double>(1.0);

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progressNotifier.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _progressNotifier.value = 1.0;
    final tickRateMs = 50;
    final totalTicks = (_secondsPerQuestion * 1000) / tickRateMs;
    int currentTick = 0;

    _timer = Timer.periodic(Duration(milliseconds: tickRateMs), (timer) {
      currentTick++;
      if (currentTick >= totalTicks) {
        timer.cancel();
        _progressNotifier.value = 0.0;
        if (!_answered) _handleTimeout();
      } else {
        _progressNotifier.value = 1.0 - (currentTick / totalTicks);
      }
    });
  }

  Future<void> _loadQuestions() async {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);

    // Load event to get secondsPerQuestion
    final eventDoc = await firestoreService.getEventById(widget.eventId);
    if (eventDoc != null) {
      _secondsPerQuestion = eventDoc.secondsPerQuestion;
    }

    final snapshot = await firestoreService.getQuizQuestionsStream(widget.eventId).first;
    if (mounted) {
      setState(() {
        _questions = snapshot;
        _isLoading = false;
      });
      if (_questions.isNotEmpty) {
        _startTimer();
      }
    }
  }

  void _handleTimeout() {
    if (!_answered && mounted) {
      HapticFeedback.heavyImpact();
      setState(() {
        _answered = true;
        _waitingForNext = true;
      });
      Future.delayed(const Duration(milliseconds: 1500), _nextQuestion);
    }
  }

  void _selectOption(int index) {
    if (_answered) return;
    HapticFeedback.mediumImpact();
    _timer?.cancel();
    final correct = _questions[_currentIndex]['correctIndex'] as int;
    setState(() {
      _selectedOption = index;
      _answered = true;
      if (index == correct) {
        _score++;
      }
    });
    Future.delayed(const Duration(milliseconds: 1200), _nextQuestion);
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _answered = false;
        _waitingForNext = false;
      });
      _startTimer();
    } else {
      _stopwatch.stop();
      _submitResults();
    }
  }

  Future<void> _submitResults() async {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    final user = authService.currentUser;
    final profile = authService.cachedUserProfile;

    if (user != null) {
      await firestoreService.submitQuizScore(
        eventId: widget.eventId,
        odtuserId: user.uid,
        userName: profile?.fullName ?? user.email ?? 'Player',
        score: _score,
        totalQuestions: _questions.length,
        timeTakenMs: _stopwatch.elapsedMilliseconds,
      );
      // Award XP
      if (_score > 0) {
        await firestoreService.updateUserXP(user.uid, _score * 10);
      }
    }
    
    // Ensure GameStatus flips to finished so everybody transitions
    await firestoreService.updateGameStatus(widget.eventId, 'finished');
    if (mounted) setState(() => _quizFinished = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            ZoomIn(child: Icon(LucideIcons.gamepad2, size: 64, color: colorScheme.primary)),
            const SizedBox(height: 24),
            CircularProgressIndicator(color: colorScheme.primary),
            const SizedBox(height: 16),
            Text(l.get('loadingQuiz'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          ]),
        ),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l.get('liveQuiz'))),
        body: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(LucideIcons.fileQuestion, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(l.get('noQuestionsYet'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          ]),
        ),
      );
    }

    if (_quizFinished) {
      return _buildResultView(context);
    }

    final question = _questions[_currentIndex];
    final options = List<String>.from(question['options'] ?? []);
    final correctIdx = question['correctIndex'] as int;
    final optionColors = [Colors.red.shade400, Colors.blue.shade400, Colors.amber.shade600, Colors.green.shade500];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header: Progress + Timer ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${_currentIndex + 1} / ${_questions.length}',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        ValueListenableBuilder<double>(
                          valueListenable: _progressNotifier,
                          builder: (context, value, child) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: value,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  value < 0.3 ? Colors.red : colorScheme.primary,
                                ),
                                minHeight: 6,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Timer countdown text
                  ValueListenableBuilder<double>(
                    valueListenable: _progressNotifier,
                    builder: (context, value, child) {
                      final remaining = (_secondsPerQuestion * value).ceil();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: value < 0.3 ? Colors.red.withAlpha(25) : colorScheme.primary.withAlpha(25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('${remaining}s',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16,
                                color: value < 0.3 ? Colors.red : colorScheme.primary)),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.trophy, size: 16, color: colorScheme.primary),
                        const SizedBox(width: 4),
                        Text('$_score', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── "Wait for next" overlay ──
            if (_waitingForNext) ...[
              Expanded(child: Center(child: FadeIn(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(LucideIcons.clock, size: 48, color: Colors.orange.shade400),
                const SizedBox(height: 16),
                Text(l.get('timeUp'), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.orange.shade400)),
                const SizedBox(height: 8),
                Text(l.get('movingToNext'), style: TextStyle(color: Colors.grey.shade500)),
              ])))),
            ] else ...[
              // ── Question Card ──
              Expanded(
                flex: 2,
                child: FadeIn(
                  key: ValueKey(_currentIndex),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colorScheme.primary, colorScheme.primary.withAlpha(200)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(color: colorScheme.primary.withAlpha(60), blurRadius: 20, offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        question['question'] ?? '',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, height: 1.4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // ── Answer Options ──
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.count(
                    crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12,
                    childAspectRatio: 1.6,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(options.length, (index) {
                      final isSelected = _selectedOption == index;
                      final isCorrect = index == correctIdx;
                      Color bgColor = optionColors[index];

                      if (_answered) {
                        if (isCorrect) {
                          bgColor = Colors.green;
                        } else if (isSelected && !isCorrect) {
                          bgColor = Colors.red.shade700;
                        } else {
                          bgColor = bgColor.withAlpha(60);
                        }
                      }

                      return FadeInUp(
                        delay: Duration(milliseconds: 80 * index),
                        child: GestureDetector(
                          onTap: () => _selectOption(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isSelected
                                  ? [BoxShadow(color: bgColor.withAlpha(100), blurRadius: 12, offset: const Offset(0, 4))]
                                  : [],
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_answered && isCorrect)
                                      const Icon(Icons.check_circle, color: Colors.white, size: 22)
                                    else if (_answered && isSelected && !isCorrect)
                                      const Icon(Icons.cancel, color: Colors.white, size: 22),
                                    if (_answered && (isCorrect || (isSelected && !isCorrect)))
                                      const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        options[index],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: _answered && !isCorrect && !isSelected ? Colors.grey : Colors.white,
                                          fontSize: 16, fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultView(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final percentage = _questions.isNotEmpty ? (_score / _questions.length * 100).round() : 0;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: FadeInUp(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ZoomIn(
                    child: Container(
                      width: 120, height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: percentage >= 70
                              ? [Colors.green.shade400, Colors.green.shade600]
                              : [colorScheme.primary, colorScheme.secondary],
                        ),
                        boxShadow: [BoxShadow(color: colorScheme.primary.withAlpha(60), blurRadius: 30, offset: const Offset(0, 10))],
                      ),
                      child: Center(
                        child: Text('$percentage%',
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(percentage >= 70 ? l.get('quizGreat') : l.get('quizGoodTry'),
                      style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('${l.get('youScored')} $_score / ${_questions.length}',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity, height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/quiz-results/${widget.eventId}');
                      },
                      icon: const Icon(LucideIcons.trophy, color: Colors.white),
                      label: Text(l.get('viewLeaderboard'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.get('close'), style: TextStyle(color: Colors.grey.shade500)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
