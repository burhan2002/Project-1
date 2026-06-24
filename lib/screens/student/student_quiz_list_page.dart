import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/classroom.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import 'take_quiz_page.dart';

class StudentQuizListPage extends StatefulWidget {
  final Classroom classroom;
  final String userId;

  const StudentQuizListPage({
    super.key,
    required this.classroom,
    required this.userId,
  });

  @override
  State<StudentQuizListPage> createState() => _StudentQuizListPageState();
}

class _StudentQuizListPageState extends State<StudentQuizListPage> {
  final _quizService = QuizService();
  bool _loading = true;
  List<QuizForm> _quizzes = [];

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
      final quizzes = await _quizService.getQuizzesForClass(
        widget.classroom.id,
        onlyPublished: true,
      );
      if (mounted) setState(() => _quizzes = quizzes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load quizzes: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: const Text('Quizzes'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
          ? Center(
              child: Text(
                'No quizzes available',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _quizzes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final q = _quizzes[index];
                return Card(
                  color: isDark ? Colors.grey.shade900 : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: isDark
                        ? const BorderSide(color: Colors.white10)
                        : BorderSide.none,
                  ),
                  child: ListTile(
                    title: Text(
                      q.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      q.description.isEmpty ? 'Quiz' : q.description,
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                    trailing: Icon(
                      Icons.play_arrow_rounded,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TakeQuizPage(
                            classroom: widget.classroom,
                            quiz: q,
                            userId: widget.userId,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
