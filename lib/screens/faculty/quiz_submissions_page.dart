import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import 'student_quiz_answers_page.dart';

class QuizSubmissionsPage extends StatefulWidget {
  final QuizForm quiz;

  const QuizSubmissionsPage({super.key, required this.quiz});

  @override
  State<QuizSubmissionsPage> createState() => _QuizSubmissionsPageState();
}

class _QuizSubmissionsPageState extends State<QuizSubmissionsPage> {
  final _quizService = QuizService();
  bool _loading = true;
  List<Map<String, dynamic>> _attempts = [];
  late QuizForm _quiz;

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
      final attempts = await _quizService.getAttemptsForQuiz(_quiz.id);
      if (mounted) {
        setState(() {
          _attempts = attempts;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load submissions: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleMarksheet() async {
    HapticFeedback.selectionClick();
    final nextState = !_quiz.marksheetPublished;
    try {
      await _quizService.setMarksheetPublished(_quiz.id, nextState);
      setState(() {
        _quiz = QuizForm(
          id: _quiz.id,
          classroomId: _quiz.classroomId,
          title: _quiz.title,
          description: _quiz.description,
          isPublished: _quiz.isPublished,
          answersPublished: _quiz.answersPublished,
          showScoreAfterSubmit: _quiz.showScoreAfterSubmit,
          marksheetPublished: nextState,
          openAt: _quiz.openAt,
          closeAt: _quiz.closeAt,
          durationMinutes: _quiz.durationMinutes,
          createdAt: _quiz.createdAt,
        );
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextState ? '✅ Marksheet published' : 'Marksheet hidden',
          ),
          backgroundColor: nextState ? Colors.green : Colors.grey.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update marksheet: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: const Text('Submissions'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Publish Marksheet',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        _quiz.marksheetPublished
                            ? 'Students can see their scores'
                            : 'Scores are hidden from students',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _quiz.marksheetPublished,
                  onChanged: (val) => _toggleMarksheet(),
                  activeColor: const Color(0xFF667eea),
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _attempts.isEmpty
                ? Center(
                    child: Text(
                      'No submissions yet',
                      style: TextStyle(
                        color: isDark ? Colors.white38 : Colors.grey.shade500,
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _attempts.length,
                    separatorBuilder: (context, index) => Divider(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                    ),
                    itemBuilder: (context, index) {
                      final attempt = _attempts[index];

                      final studentEmail =
                          attempt['app_users']?['email'] ?? 'Unknown student';
                      final submittedAtStr = attempt['submitted_at'] as String?;
                      final submittedAt = submittedAtStr != null
                          ? DateTime.parse(submittedAtStr)
                          : null;
                      final score = attempt['score'] as num?;
                      final maxScore = attempt['max_score'] as num?;
                      final attemptId = attempt['id'] as String? ?? '';

                      final timeString = submittedAt != null
                          ? DateFormat(
                              'MMM d, yyyy • h:mm a',
                            ).format(submittedAt)
                          : 'Unknown time';

                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StudentQuizAnswersPage(
                                attemptId: attemptId,
                                studentEmail: studentEmail,
                                quiz: _quiz,
                                score: score?.toDouble(),
                                maxScore: maxScore?.toDouble(),
                                submittedAt: submittedAt,
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: const Color(
                              0xFF667eea,
                            ).withOpacity(isDark ? 0.2 : 0.1),
                            child: Text(
                              studentEmail.isNotEmpty
                                  ? studentEmail[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Color(0xFF667eea),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            studentEmail,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          subtitle: Text(
                            'Submitted: $timeString',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      score != null &&
                                          maxScore != null &&
                                          score > (maxScore / 2)
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  score != null && maxScore != null
                                      ? '${score.toInt()} / ${maxScore.toInt()}'
                                      : 'Pending',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        score != null &&
                                            maxScore != null &&
                                            score > (maxScore / 2)
                                        ? Colors.green.shade700
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.chevron_right,
                                color: isDark
                                    ? Colors.white24
                                    : Colors.grey.shade400,
                              ),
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
