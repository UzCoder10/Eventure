import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/services/firestore_service.dart';
import '../../core/l10n/app_localizations.dart';

class QuizBuilderScreen extends StatefulWidget {
  final String eventId;
  const QuizBuilderScreen({super.key, required this.eventId});

  @override
  State<QuizBuilderScreen> createState() => _QuizBuilderScreenState();
}

class _QuizBuilderScreenState extends State<QuizBuilderScreen> {
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());
  final _secondsController = TextEditingController(text: '15');
  int _correctIndex = 0;
  bool _isSaving = false;
  DateTime? _scheduledTime;

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) { c.dispose(); }
    _secondsController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _questionController.clear();
    for (final c in _optionControllers) { c.clear(); }
    setState(() => _correctIndex = 0);
  }

  Future<void> _addQuestion() async {
    final question = _questionController.text.trim();
    final options = _optionControllers.map((c) => c.text.trim()).toList();

    if (question.isEmpty || options.any((o) => o.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).get('fillRequired')),
            backgroundColor: Colors.red.shade400),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      await firestoreService.addQuizQuestion(widget.eventId, {
        'question': question,
        'options': options,
        'correctIndex': _correctIndex,
      });
      _resetForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).get('questionAdded')),
              backgroundColor: Colors.green.shade400),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e'), backgroundColor: Colors.red.shade400),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickScheduleTime() async {
    final date = await showDatePicker(
      context: context, initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null || !mounted) return;
    setState(() {
      _scheduledTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _saveSchedule() async {
    final seconds = int.tryParse(_secondsController.text) ?? 15;
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    await firestoreService.updateQuizSchedule(
      widget.eventId,
      startTime: _scheduledTime,
      secondsPerQuestion: seconds,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).get('scheduleSaved')),
            backgroundColor: Colors.green.shade400),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('quizBuilder'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: Column(
        children: [
          // ── Schedule & Settings Card ──
          FadeInDown(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [colorScheme.primary.withAlpha(20), colorScheme.secondary.withAlpha(15)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.primary.withAlpha(50)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(LucideIcons.settings, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(l.get('quizSettings'), style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary, fontSize: 15)),
                ]),
                const SizedBox(height: 12),
                // Seconds per question
                Row(children: [
                  const Icon(LucideIcons.timer, size: 18),
                  const SizedBox(width: 8),
                  Text(l.get('secondsPerQ'), style: const TextStyle(fontWeight: FontWeight.w500)),
                  const Spacer(),
                  SizedBox(
                    width: 70,
                    child: TextField(
                      controller: _secondsController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                        suffixText: 's',
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                // Schedule time
                Row(children: [
                  const Icon(LucideIcons.calendarClock, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    _scheduledTime != null
                        ? '${l.get('scheduledFor')}: ${_scheduledTime!.day}/${_scheduledTime!.month} ${_scheduledTime!.hour.toString().padLeft(2, '0')}:${_scheduledTime!.minute.toString().padLeft(2, '0')}'
                        : l.get('noSchedule'),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  )),
                  TextButton.icon(
                    onPressed: _pickScheduleTime,
                    icon: Icon(LucideIcons.clock, size: 16, color: colorScheme.primary),
                    label: Text(l.get('schedule'), style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saveSchedule,
                    icon: const Icon(LucideIcons.save, size: 18, color: Colors.white),
                    label: Text(l.get('saveSettings'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ]),
            ),
          ),

          // ── Question Builder Form ──
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: FadeInDown(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.get('addQuestion'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _questionController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: l.get('questionHint'),
                        prefixIcon: const Icon(LucideIcons.helpCircle),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        filled: true,
                        fillColor: colorScheme.surface,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(l.get('options'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ...List.generate(4, (index) {
                      final optionLabels = ['A', 'B', 'C', 'D'];
                      final isCorrect = _correctIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                setState(() => _correctIndex = index);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: isCorrect ? Colors.green : colorScheme.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: isCorrect ? Colors.green : Colors.grey, width: 2),
                                ),
                                child: Center(
                                  child: isCorrect
                                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                                      : Text(optionLabels[index], style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _optionControllers[index],
                                decoration: InputDecoration(
                                  hintText: '${l.get('option')} ${optionLabels[index]}',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  filled: true,
                                  fillColor: isCorrect ? Colors.green.withAlpha(15) : colorScheme.surface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(l.get('tapCorrectAnswer'), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _addQuestion,
                        icon: _isSaving
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(LucideIcons.plusCircle, color: Colors.white),
                        label: Text(_isSaving ? '...' : l.get('addQuestion'),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ── Existing Questions List ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            alignment: Alignment.centerLeft,
            child: Text(l.get('existingQuestions'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            flex: 1,
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: firestoreService.getQuizQuestionsStream(widget.eventId),
              builder: (context, snapshot) {
                final questions = snapshot.data ?? [];
                if (questions.isEmpty) {
                  return Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(LucideIcons.fileQuestion, size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text(l.get('noQuestionsYet'), style: TextStyle(color: Colors.grey.shade500)),
                    ]),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: questions.length,
                  itemBuilder: (context, index) {
                    final q = questions[index];
                    return FadeInRight(
                      delay: Duration(milliseconds: 50 * index),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Material(color: Colors.transparent, child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.primary.withAlpha(30),
                            child: Text('${index + 1}', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(q['question'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${(q['options'] as List?)?.length ?? 0} ${l.get('options').toLowerCase()}',
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          trailing: IconButton(
                            icon: Icon(LucideIcons.trash2, color: Colors.red.shade400, size: 20),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              firestoreService.deleteQuizQuestion(widget.eventId, q['id']);
                            },
                          ),
                        )),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
