import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/classroom.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import 'quiz_submissions_page.dart';

class QuizBuilderPage extends StatefulWidget {
  final Classroom classroom;
  final QuizForm quiz;

  const QuizBuilderPage({
    super.key,
    required this.classroom,
    required this.quiz,
  });

  @override
  State<QuizBuilderPage> createState() => _QuizBuilderPageState();
}

class _QuizBuilderPageState extends State<QuizBuilderPage> {
  final _quizService = QuizService();
  bool _loading = true;
  QuizForm? _quiz;
  List<QuizQuestion> _questions = [];
  final Map<String, List<QuizOption>> _optionsByQuestion = {};

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _quiz = widget.quiz;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final qs = await _quizService.getQuestions(widget.quiz.id);
      final optionsBy = <String, List<QuizOption>>{};
      for (final q in qs) {
        if (q.type == QuizQuestionType.mcq) {
          optionsBy[q.id] = await _quizService.getOptions(q.id);
        }
      }
      if (mounted) {
        setState(() {
          _questions = qs;
          _optionsByQuestion
            ..clear()
            ..addAll(optionsBy);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load quiz builder: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addQuestion() async {
    HapticFeedback.mediumImpact();
    QuizQuestionType type = QuizQuestionType.mcq;
    final promptCtrl = TextEditingController();
    final pointsCtrl = TextEditingController(text: '1');
    final modelAnswerCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Add question'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<QuizQuestionType>(
                value: type,
                items: const [
                  DropdownMenuItem(
                    value: QuizQuestionType.mcq,
                    child: Text('Multiple choice'),
                  ),
                  DropdownMenuItem(
                    value: QuizQuestionType.short,
                    child: Text('Short answer'),
                  ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setStateDialog(() => type = v);
                },
                decoration: const InputDecoration(labelText: 'Type'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: promptCtrl,
                decoration: const InputDecoration(labelText: 'Question'),
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pointsCtrl,
                decoration: const InputDecoration(labelText: 'Points'),
                keyboardType: TextInputType.number,
              ),
              if (type == QuizQuestionType.short) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: modelAnswerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Model answer (optional)',
                  ),
                  maxLines: 3,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF667eea),
                foregroundColor: Colors.white,
              ),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) {
      promptCtrl.dispose();
      pointsCtrl.dispose();
      modelAnswerCtrl.dispose();
      return;
    }

    final prompt = promptCtrl.text.trim();
    final points = int.tryParse(pointsCtrl.text.trim()) ?? 1;
    final modelAnswer = modelAnswerCtrl.text.trim();
    promptCtrl.dispose();
    pointsCtrl.dispose();
    modelAnswerCtrl.dispose();

    if (prompt.isEmpty) return;
    try {
      final q = await _quizService.addQuestion(
        quizId: widget.quiz.id,
        type: type,
        prompt: prompt,
        points: points,
        modelAnswer: modelAnswer.isEmpty ? null : modelAnswer,
      );

      if (q.type == QuizQuestionType.mcq) {
        await _editMcqOptions(q);
      }

      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to add question: $e')));
    }
  }

  Future<void> _editMcqOptions(QuizQuestion question) async {
    final current = List<QuizOption>.from(
      _optionsByQuestion[question.id] ?? const [],
    );
    final controllers = <TextEditingController>[];
    final correct = <bool>[];

    if (current.isEmpty) {
      for (var i = 0; i < 4; i++) {
        controllers.add(TextEditingController());
        correct.add(i == 0);
      }
    } else {
      for (final o in current) {
        controllers.add(TextEditingController(text: o.label));
        correct.add(o.isCorrect);
      }
      while (controllers.length < 2) {
        controllers.add(TextEditingController());
        correct.add(false);
      }
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Options (choose correct)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(controllers.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Radio<bool>(
                      value: true,
                      groupValue: correct[i],
                      onChanged: (_) {
                        for (var j = 0; j < correct.length; j++) {
                          correct[j] = j == i;
                        }
                        (ctx as Element).markNeedsBuild();
                      },
                    ),
                    Expanded(
                      child: TextField(
                        controller: controllers[i],
                        decoration: InputDecoration(
                          labelText: 'Option ${i + 1}',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667eea),
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final payload = <Map<String, dynamic>>[];
    for (var i = 0; i < controllers.length; i++) {
      payload.add({
        'id': i < current.length ? current[i].id : null,
        'label': controllers[i].text.trim(),
        'is_correct': correct[i],
      });
      controllers[i].dispose();
    }

    if (ok != true) return;

    await _quizService.upsertOptions(questionId: question.id, options: payload);
  }

  Future<void> _togglePublish() async {
    if (_quiz == null) return;
    HapticFeedback.selectionClick();
    try {
      final next = !_quiz!.isPublished;
      await _quizService.setPublished(_quiz!.id, next);
      final updated = QuizForm(
        id: _quiz!.id,
        classroomId: _quiz!.classroomId,
        title: _quiz!.title,
        description: _quiz!.description,
        isPublished: next,
        answersPublished: _quiz!.answersPublished,
        openAt: _quiz!.openAt,
        closeAt: _quiz!.closeAt,
        durationMinutes: _quiz!.durationMinutes,
        showScoreAfterSubmit: _quiz!.showScoreAfterSubmit,
        marksheetPublished: _quiz!.marksheetPublished,
        createdAt: _quiz!.createdAt,
      );
      setState(() => _quiz = updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next ? '✅ Published' : 'Saved as draft'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: next ? Colors.green : Colors.grey.shade800,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update publish state: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quiz = _quiz ?? widget.quiz;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(quiz.title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: quiz.isPublished
                ? () async {
                    HapticFeedback.selectionClick();
                    try {
                      final next = !quiz.answersPublished;
                      await _quizService.setAnswersPublished(quiz.id, next);
                      setState(() {
                        _quiz = QuizForm(
                          id: quiz.id,
                          classroomId: quiz.classroomId,
                          title: quiz.title,
                          description: quiz.description,
                          isPublished: quiz.isPublished,
                          answersPublished: next,
                          openAt: quiz.openAt,
                          closeAt: quiz.closeAt,
                          durationMinutes: quiz.durationMinutes,
                          showScoreAfterSubmit: quiz.showScoreAfterSubmit,
                          marksheetPublished: quiz.marksheetPublished,
                          createdAt: quiz.createdAt,
                        );
                      });
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            next ? '✅ Answers published' : 'Answers hidden',
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: next
                              ? Colors.green
                              : Colors.grey.shade800,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to update answers publish: $e'),
                        ),
                      );
                    }
                  }
                : null,
            child: Text(
              quiz.answersPublished ? 'Hide answers' : 'Publish answers',
              style: TextStyle(
                color: quiz.isPublished
                    ? Colors.white
                    : Colors.white.withOpacity(0.5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: _togglePublish,
            child: Text(
              quiz.isPublished ? 'Unpublish' : 'Publish',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'View Submissions',
            icon: const Icon(Icons.people_alt),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QuizSubmissionsPage(quiz: quiz),
                ),
              );
            },
          ),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: const Color(0xFF667eea),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add question'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
          ? Center(
              child: Text(
                'No questions yet',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _questions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final q = _questions[index];
                final typeLabel = q.type == QuizQuestionType.short
                    ? 'Short'
                    : 'MCQ';
                final options =
                    _optionsByQuestion[q.id] ?? const <QuizOption>[];

                return Card(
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
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF11998e,
                                ).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$typeLabel • ${q.points}pt',
                                style: const TextStyle(
                                  color: Color(0xFF11998e),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (q.type == QuizQuestionType.mcq)
                              TextButton(
                                onPressed: () async {
                                  await _editMcqOptions(q);
                                  await _load();
                                },
                                child: const Text('Edit options'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${q.position}. ${q.prompt}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        if (q.type == QuizQuestionType.short &&
                            (q.modelAnswer ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Model answer: ${q.modelAnswer}',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white54
                                  : Colors.grey.shade700,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        if (q.type == QuizQuestionType.mcq &&
                            options.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...options.map(
                            (o) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    o.isCorrect
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                    size: 16,
                                    color: o.isCorrect
                                        ? Colors.green
                                        : (isDark
                                              ? Colors.white24
                                              : Colors.grey.shade400),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      o.label,
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
