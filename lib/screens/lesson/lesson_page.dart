import 'package:flutter/material.dart';

import '../../data/cpp_lessons.dart';

class LessonPage extends StatelessWidget {
  const LessonPage({super.key, required this.lessonIndex});

  final int lessonIndex;

  void _openLesson(BuildContext context, int index) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LessonPage(lessonIndex: index)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = cppLessons[lessonIndex];
    final hasPrevious = lessonIndex > 0;
    final hasNext = lessonIndex < cppLessons.length - 1;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(lesson.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lesson.title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              lesson.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            Text(
              'Example Code',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                lesson.codeExample,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'monospace',
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: hasPrevious
                    ? () => _openLesson(context, lessonIndex - 1)
                    : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: hasNext
                    ? () => _openLesson(context, lessonIndex + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
