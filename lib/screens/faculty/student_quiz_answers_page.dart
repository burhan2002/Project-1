import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/quiz.dart';
import '../../services/quiz_service.dart';

class StudentQuizAnswersPage extends StatefulWidget {
  final String attemptId;
  final String studentEmail;
  final double? score;
  final double? maxScore;
  final DateTime? submittedAt;
  final QuizForm quiz;

  const StudentQuizAnswersPage({
    super.key,
    required this.attemptId,
    required this.studentEmail,
    required this.quiz,
    this.score,
    this.maxScore,
    this.submittedAt,
  });

  @override
  State<StudentQuizAnswersPage> createState() => _StudentQuizAnswersPageState();
}

class _StudentQuizAnswersPageState extends State<StudentQuizAnswersPage> {
  final _quizService = QuizService();
  bool _loading = true;
  List<Map<String, dynamic>> _answers = [];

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

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _quizService.getAnswersForAttempt(widget.attemptId);
      if (mounted) setState(() => _answers = data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load answers: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final score = widget.score;
    final maxScore = widget.maxScore;
    final percent = (score != null && maxScore != null && maxScore > 0)
        ? score / maxScore
        : null;
    final passed = percent != null && percent >= 0.5;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: Text(
          widget.studentEmail.split('@').first,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: _primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF667eea).withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white.withOpacity(0.2),
                              child: Text(
                                widget.studentEmail.isNotEmpty
                                    ? widget.studentEmail[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.studentEmail,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (widget.submittedAt != null)
                                    Text(
                                      'Submitted: ${DateFormat('MMM d, yyyy • h:mm a').format(widget.submittedAt!)}',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.8),
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (score != null && maxScore != null) ...[
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _scoreStat(
                                'Score',
                                '${score.toInt()} / ${maxScore.toInt()}',
                              ),
                              Container(
                                height: 40,
                                width: 1,
                                color: Colors.white.withOpacity(0.3),
                              ),
                              _scoreStat(
                                'Percentage',
                                '${(percent! * 100).toStringAsFixed(0)}%',
                              ),
                              Container(
                                height: 40,
                                width: 1,
                                color: Colors.white.withOpacity(0.3),
                              ),
                              _scoreStat(
                                'Result',
                                passed ? '✅ Pass' : '❌ Fail',
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: percent,
                              minHeight: 8,
                              backgroundColor: Colors.white.withOpacity(0.25),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                passed
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${_answers.length} Question${_answers.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF667eea),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 10)),

                _answers.isEmpty
                    ? SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.quiz_outlined,
                                size: 56,
                                color: isDark
                                    ? Colors.white10
                                    : Colors.grey.shade300,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No answers recorded',
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.grey.shade500,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _buildAnswerCard(i, _answers[i], isDark),
                          childCount: _answers.length,
                        ),
                      ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    );
  }

  Widget _scoreStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildAnswerCard(int index, Map<String, dynamic> data, bool isDark) {
    final question = data['question'] as QuizQuestion;
    final options = data['options'] as List<QuizOption>;
    final selectedOptionId = data['selected_option_id'] as String?;
    final shortText = data['short_text'] as String?;
    final isCorrect = data['is_correct'] as bool;
    final pointsEarned = data['points_earned'] as double;
    final isMcq = question.type == QuizQuestionType.mcq;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMcq
              ? (isCorrect
                    ? Colors.green.withOpacity(0.3)
                    : selectedOptionId != null
                    ? Colors.red.withOpacity(0.3)
                    : (isDark ? Colors.white10 : Colors.grey.shade200))
              : (isDark ? Colors.blue.withOpacity(0.2) : Colors.blue.shade100),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: _primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Q${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    question.prompt,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1a1a2e),
                      height: 1.4,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isMcq
                        ? (isCorrect
                              ? (isDark
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.green.shade50)
                              : selectedOptionId != null
                              ? (isDark
                                    ? Colors.red.withOpacity(0.1)
                                    : Colors.red.shade50)
                              : (isDark
                                    ? Colors.white.withOpacity(0.05)
                                    : Colors.grey.shade100))
                        : (isDark
                              ? Colors.blue.withOpacity(0.1)
                              : Colors.blue.shade50),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isMcq
                        ? '${pointsEarned.toInt()} / ${question.points} pts'
                        : '${question.points} pts',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isMcq
                          ? (isCorrect
                                ? (isDark
                                      ? Colors.green.shade300
                                      : Colors.green.shade700)
                                : selectedOptionId != null
                                ? (isDark
                                      ? Colors.red.shade300
                                      : Colors.red.shade700)
                                : (isDark
                                      ? Colors.white38
                                      : Colors.grey.shade600))
                          : (isDark
                                ? Colors.blue.shade300
                                : Colors.blue.shade700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: isDark ? Colors.white10 : Colors.grey.shade200,
            ),
            const SizedBox(height: 12),

            if (isMcq) ...[
              ...options.map((opt) {
                final isSelected = opt.id == selectedOptionId;
                final isOptionCorrect = opt.isCorrect;

                Color bgColor = isDark
                    ? Colors.white.withOpacity(0.03)
                    : Colors.grey.shade50;
                Color borderColor = isDark
                    ? Colors.white10
                    : Colors.grey.shade200;
                Color textColor = isDark
                    ? Colors.white54
                    : Colors.grey.shade800;
                IconData? trailingIcon;
                Color? iconColor;

                if (isOptionCorrect) {
                  bgColor = isDark
                      ? Colors.green.withOpacity(0.1)
                      : Colors.green.shade50;
                  borderColor = isDark
                      ? Colors.green.shade700
                      : Colors.green.shade300;
                  textColor = isDark
                      ? Colors.green.shade300
                      : Colors.green.shade800;
                  trailingIcon = Icons.check_circle;
                  iconColor = isDark
                      ? Colors.green.shade300
                      : Colors.green.shade600;
                }
                if (isSelected && !isOptionCorrect) {
                  bgColor = isDark
                      ? Colors.red.withOpacity(0.1)
                      : Colors.red.shade50;
                  borderColor = isDark
                      ? Colors.red.shade700
                      : Colors.red.shade300;
                  textColor = isDark
                      ? Colors.red.shade300
                      : Colors.red.shade800;
                  trailingIcon = Icons.cancel;
                  iconColor = isDark
                      ? Colors.red.shade300
                      : Colors.red.shade600;
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 14,
                            color: textColor,
                            fontWeight: isSelected || isOptionCorrect
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isOptionCorrect
                                ? (isDark
                                      ? Colors.green.shade900
                                      : Colors.green.shade100)
                                : (isDark
                                      ? Colors.red.shade900
                                      : Colors.red.shade100),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Student\'s Answer',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isOptionCorrect
                                  ? (isDark
                                        ? Colors.green.shade100
                                        : Colors.green.shade700)
                                  : (isDark
                                        ? Colors.red.shade100
                                        : Colors.red.shade700),
                            ),
                          ),
                        ),
                      if (trailingIcon != null)
                        Icon(trailingIcon, size: 20, color: iconColor),
                    ],
                  ),
                );
              }),
              if (selectedOptionId == null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.help_outline,
                        color: isDark ? Colors.white24 : Colors.grey.shade500,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'No answer selected',
                        style: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
            ] else ...[
              Text(
                'Student\'s Answer:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? Colors.blue.shade300
                      : const Color(0xFF667eea),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.blue.withOpacity(0.1)
                      : const Color(0xFFF0F2FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? Colors.blue.withOpacity(0.3)
                        : const Color(0xFF667eea).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  shortText?.isNotEmpty == true
                      ? shortText!
                      : '(No answer provided)',
                  style: TextStyle(
                    fontSize: 14,
                    color: shortText?.isNotEmpty == true
                        ? (isDark ? Colors.white70 : Colors.black87)
                        : (isDark ? Colors.white24 : Colors.grey.shade500),
                    fontStyle: shortText?.isNotEmpty == true
                        ? FontStyle.normal
                        : FontStyle.italic,
                  ),
                ),
              ),
              if (question.modelAnswer?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                const Text(
                  'Model Answer:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.green,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.green.withOpacity(0.1)
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? Colors.green.shade700
                          : Colors.green.shade200,
                    ),
                  ),
                  child: Text(
                    question.modelAnswer!,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? Colors.green.shade300
                          : Colors.green.shade800,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
