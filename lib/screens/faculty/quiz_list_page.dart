import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/classroom.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import 'quiz_builder_page.dart';

class QuizListPage extends StatefulWidget {
  final Classroom classroom;

  const QuizListPage({super.key, required this.classroom});

  @override
  State<QuizListPage> createState() => _QuizListPageState();
}

class _QuizListPageState extends State<QuizListPage> {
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

  Future<void> _createQuiz() async {
    HapticFeedback.mediumImpact();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final durationCtrl = TextEditingController();

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Quiz'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: durationCtrl,
              decoration: const InputDecoration(
                labelText: 'Duration minutes (optional)',
              ),
              keyboardType: TextInputType.number,
            ),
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
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (res != true) return;
    final title = titleCtrl.text.trim();
    if (title.isEmpty) return;

    final duration = int.tryParse(durationCtrl.text.trim());

    try {
      final quiz = await _quizService.createQuiz(
        classroomId: widget.classroom.id,
        title: title,
        description: descCtrl.text.trim(),
        durationMinutes: duration,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              QuizBuilderPage(classroom: widget.classroom, quiz: quiz),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create quiz: $e')));
    } finally {
      titleCtrl.dispose();
      descCtrl.dispose();
      durationCtrl.dispose();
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
          IconButton(onPressed: _createQuiz, icon: const Icon(Icons.add)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
          ? Center(
              child: Text(
                'No quizzes yet',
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
                final status = q.isPublished ? 'Published' : 'Draft';
                final created = q.createdAt == null
                    ? ''
                    : DateFormat('yyyy-MM-dd').format(q.createdAt!);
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
                      '$status${created.isEmpty ? '' : ' • $created'}',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => QuizBuilderPage(
                            classroom: widget.classroom,
                            quiz: q,
                          ),
                        ),
                      );
                      await _load();
                    },
                  ),
                );
              },
            ),
    );
  }
}
