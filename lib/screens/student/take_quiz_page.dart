import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/classroom.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';

class TakeQuizPage extends StatefulWidget {
  final Classroom classroom;
  final QuizForm quiz;
  final String userId;

  const TakeQuizPage({
    super.key,
    required this.classroom,
    required this.quiz,
    required this.userId,
  });

  @override
  State<TakeQuizPage> createState() => _TakeQuizPageState();
}

class _TakeQuizPageState extends State<TakeQuizPage> {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  final _quizService = QuizService();
  bool _loading = true;
  bool _submitting = false;

  QuizAttempt? _attempt;
  List<QuizQuestion> _questions = [];
  final Map<String, List<QuizOption>> _optionsByQuestion = {};

  final Map<String, String?> _selectedOptionByQuestion = {};
  final Map<String, TextEditingController> _shortControllers = {};

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _shortControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final attempt = await _quizService.startAttempt(
        quizId: widget.quiz.id,
        studentUserId: widget.userId,
      );
      final qs = await _quizService.getQuestions(widget.quiz.id);
      final optionsBy = <String, List<QuizOption>>{};
      for (final q in qs) {
        if (q.type == QuizQuestionType.mcq) {
          optionsBy[q.id] = await _quizService.getOptions(q.id);
        } else {
          _shortControllers[q.id] = TextEditingController();
        }
      }
      if (mounted) {
        setState(() {
          _attempt = attempt;
          _questions = qs;
          _optionsByQuestion
            ..clear()
            ..addAll(optionsBy);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load quiz: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (_attempt == null) return;
    if (_attempt?.submittedAt != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You already submitted this quiz.')),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);
    try {
      for (final q in _questions) {
        if (q.type == QuizQuestionType.mcq) {
          await _quizService.saveAnswer(
            attemptId: _attempt!.id,
            questionId: q.id,
            selectedOptionId: _selectedOptionByQuestion[q.id],
          );
        } else {
          await _quizService.saveAnswer(
            attemptId: _attempt!.id,
            questionId: q.id,
            shortText: _shortControllers[q.id]?.text.trim(),
          );
        }
      }

      final result = await _quizService.submitAttempt(_attempt!.id);
      if (!mounted) return;
      setState(() => _attempt = result);

      final showScore = widget.quiz.showScoreAfterSubmit;
      final scoreText = (result.score == null || result.maxScore == null)
          ? 'Submitted'
          : 'Score: ${result.score!.toStringAsFixed(1)} / ${result.maxScore!.toStringAsFixed(1)}';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(showScore ? scoreText : '✅ Submitted'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final readOnly = _attempt?.submittedAt != null;
    final canShowAnswers = widget.quiz.answersPublished && readOnly;
    final canShowScore =
        readOnly && widget.quiz.marksheetPublished && _attempt?.score != null;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(widget.quiz.title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ElevatedButton.icon(
            onPressed: (_loading || _submitting || readOnly) ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667eea),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            icon: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send, size: 18),
            label: Text(
              readOnly ? 'Submitted' : 'Submit',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
          ? Center(
              child: Text(
                'No questions',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
            )
          : Column(
              children: [
                if (canShowScore)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 20,
                    ),
                    margin: const EdgeInsets.all(16).copyWith(bottom: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.green.shade900.withOpacity(0.3)
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.green.shade700
                            : Colors.green.shade200,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Your Score',
                          style: TextStyle(
                            color: isDark
                                ? Colors.green.shade300
                                : Colors.green.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_attempt!.score!.toStringAsFixed(1)} / ${_attempt!.maxScore!.toStringAsFixed(1)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.green.shade100
                                : Colors.green.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _questions.length,
                    itemBuilder: (context, index) {
                      final q = _questions[index];
                      final options =
                          _optionsByQuestion[q.id] ?? const <QuizOption>[];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: isDark ? Colors.grey.shade900 : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: isDark
                              ? const BorderSide(color: Colors.white10)
                              : BorderSide.none,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}. ${q.prompt}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (q.type == QuizQuestionType.mcq) ...[
                                ...options.map(
                                  (o) => RadioListTile<String>(
                                    activeColor: const Color(0xFF667eea),
                                    dense: true,
                                    value: o.id,
                                    groupValue: _selectedOptionByQuestion[q.id],
                                    onChanged: readOnly
                                        ? null
                                        : (v) {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () =>
                                                  _selectedOptionByQuestion[q
                                                          .id] =
                                                      v,
                                            );
                                          },
                                    title: Text(
                                      o.label,
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                                if (canShowAnswers) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Correct: ${options.firstWhere((x) => x.isCorrect, orElse: () => options.first).label}',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.green.shade300
                                          : Colors.green.shade700,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ] else ...[
                                TextField(
                                  controller: _shortControllers[q.id],
                                  enabled: !readOnly,
                                  decoration: InputDecoration(
                                    hintText: 'Write your answer...',
                                    hintStyle: TextStyle(
                                      color: isDark
                                          ? Colors.white24
                                          : Colors.grey,
                                    ),
                                    filled: isDark,
                                    fillColor: isDark
                                        ? Colors.white.withOpacity(0.05)
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                        color: isDark
                                            ? Colors.white10
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                        color: isDark
                                            ? Colors.white10
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                  ),
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                  maxLines: 3,
                                ),
                                if (canShowAnswers &&
                                    (q.modelAnswer ?? '')
                                        .trim()
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Model answer: ${q.modelAnswer}',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.green.shade300
                                          : Colors.green.shade700,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
