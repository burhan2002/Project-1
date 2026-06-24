import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/quiz.dart';

class QuizService {
  final SupabaseClient _client = Supabase.instance.client;
  final _uuid = const Uuid();

  Future<List<QuizForm>> getQuizzesForClass(
    String classroomId, {
    bool onlyPublished = false,
  }) async {
    final resolved = onlyPublished
        ? await _client
              .from('quiz_forms')
              .select()
              .eq('classroom_id', classroomId)
              .eq('is_published', true)
              .order('created_at', ascending: false)
        : await _client
              .from('quiz_forms')
              .select()
              .eq('classroom_id', classroomId)
              .order('created_at', ascending: false);

    final rows = (resolved as List).cast<Map<String, dynamic>>();
    return rows.map(QuizForm.fromJson).toList();
  }

  Future<QuizForm?> getQuizById(String quizId) async {
    final data = await _client
        .from('quiz_forms')
        .select()
        .eq('id', quizId)
        .maybeSingle();
    if (data == null) return null;
    return QuizForm.fromJson(data);
  }

  Future<QuizForm> createQuiz({
    required String classroomId,
    required String title,
    String description = '',
    int? durationMinutes,
    DateTime? openAt,
    DateTime? closeAt,
    bool showScoreAfterSubmit = true,
  }) async {
    final inserted = await _client
        .from('quiz_forms')
        .insert({
          'id': _uuid.v4(),
          'classroom_id': classroomId,
          'title': title,
          'description': description,
          'duration_minutes': durationMinutes,
          'open_at': openAt?.toIso8601String(),
          'close_at': closeAt?.toIso8601String(),
          'show_score_after_submit': showScoreAfterSubmit,
          'answers_published': false,
          'marksheet_published': false,
          'created_by': _client.auth.currentUser?.id,
        })
        .select()
        .single();
    return QuizForm.fromJson(inserted);
  }

  Future<void> setPublished(String quizId, bool value) async {
    await _client
        .from('quiz_forms')
        .update({'is_published': value})
        .eq('id', quizId);

    if (value) {
      try {
        final quizData = await _client
            .from('quiz_forms')
            .select('title, classroom_id')
            .eq('id', quizId)
            .maybeSingle();
        if (quizData != null) {
          final title = quizData['title'] as String;
          final classroomId = quizData['classroom_id'] as String;

          final classroomData = await _client
              .from('classrooms')
              .select('name')
              .eq('id', classroomId)
              .maybeSingle();
          final className = classroomData?['name'] ?? 'Class';

          final members = await _client
              .from('classroom_members')
              .select('user_id')
              .eq('classroom_id', classroomId)
              .eq('role', 'student');

          final notifications = <Map<String, dynamic>>[];
          for (final member in members as List) {
            final userId = member['user_id'] as String?;
            if (userId != null && userId.isNotEmpty) {
              notifications.add({
                'recipient_user_id': userId,
                'type': 'quiz',
                'title': 'New Quiz in $className',
                'body': 'A new quiz "$title" has been published.',
                'classroom_id': classroomId,
                'data': {'quiz_id': quizId},
              });
            }
          }

          if (notifications.isNotEmpty) {
            await _client.from('app_notifications').insert(notifications);
          }
        }
      } catch (e) {}
    }
  }

  Future<void> setAnswersPublished(String quizId, bool value) async {
    await _client
        .from('quiz_forms')
        .update({'answers_published': value})
        .eq('id', quizId);
  }

  Future<void> setMarksheetPublished(String quizId, bool value) async {
    await _client
        .from('quiz_forms')
        .update({'marksheet_published': value})
        .eq('id', quizId);
  }

  Future<List<Map<String, dynamic>>> getAttemptsForQuiz(String quizId) async {
    final data = await _client
        .from('quiz_attempts')
        .select()
        .eq('quiz_id', quizId)
        .not('submitted_at', 'is', null)
        .order('score', ascending: false);

    final List<Map<String, dynamic>> results = [];
    final List rawData = data as List;

    if (rawData.isNotEmpty) {
      final userIds = rawData
          .map((e) => e['student_user_id'] as String)
          .toSet()
          .toList();
      if (userIds.isNotEmpty) {
        final usersData = await _client
            .from('app_users')
            .select('id, email')
            .inFilter('id', userIds);
        final emailMap = {for (var u in usersData as List) u['id']: u['email']};

        for (final row in rawData) {
          final uid = row['student_user_id'] as String;
          row['app_users'] = {'email': emailMap[uid] ?? 'Unknown'};
          results.add(row as Map<String, dynamic>);
        }
      }
    } else {
      results.addAll(rawData.cast<Map<String, dynamic>>());
    }
    return results;
  }

  Future<List<QuizQuestion>> getQuestions(String quizId) async {
    final data = await _client
        .from('quiz_questions')
        .select()
        .eq('quiz_id', quizId)
        .order('position');
    final rows = (data as List).cast<Map<String, dynamic>>();
    return rows.map(QuizQuestion.fromJson).toList();
  }

  Future<List<QuizOption>> getOptions(String questionId) async {
    final data = await _client
        .from('quiz_options')
        .select()
        .eq('question_id', questionId)
        .order('position');
    final rows = (data as List).cast<Map<String, dynamic>>();
    return rows.map(QuizOption.fromJson).toList();
  }

  Future<QuizQuestion> addQuestion({
    required String quizId,
    required QuizQuestionType type,
    required String prompt,
    int points = 1,
    String? modelAnswer,
  }) async {
    final existing = await getQuestions(quizId);
    final position = existing.isEmpty
        ? 1
        : (existing.map((q) => q.position).reduce((a, b) => a > b ? a : b) + 1);

    final inserted = await _client
        .from('quiz_questions')
        .insert({
          'id': _uuid.v4(),
          'quiz_id': quizId,
          'position': position,
          'type': type == QuizQuestionType.short ? 'short' : 'mcq',
          'prompt': prompt,
          'points': points,
          'model_answer': modelAnswer,
        })
        .select()
        .single();
    return QuizQuestion.fromJson(inserted);
  }

  Future<void> upsertOptions({
    required String questionId,
    required List<Map<String, dynamic>> options,
  }) async {
    if (options.isEmpty) return;
    final payload = <Map<String, dynamic>>[];
    for (var i = 0; i < options.length; i++) {
      final label = (options[i]['label'] as String?)?.trim() ?? '';
      if (label.isEmpty) continue;
      payload.add({
        'id': (options[i]['id'] as String?) ?? _uuid.v4(),
        'question_id': questionId,
        'position': i + 1,
        'label': label,
        'is_correct': (options[i]['is_correct'] as bool?) ?? false,
      });
    }
    if (payload.isEmpty) return;
    await _client.from('quiz_options').upsert(payload, onConflict: 'id');
  }

  Future<QuizAttempt> startAttempt({
    required String quizId,
    required String studentUserId,
  }) async {
    final existing = await _client
        .from('quiz_attempts')
        .select()
        .eq('quiz_id', quizId)
        .eq('student_user_id', studentUserId)
        .maybeSingle();

    if (existing != null) {
      return QuizAttempt.fromJson(existing);
    }

    final inserted = await _client
        .from('quiz_attempts')
        .insert({
          'id': _uuid.v4(),
          'quiz_id': quizId,
          'student_user_id': studentUserId,
          'started_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return QuizAttempt.fromJson(inserted);
  }

  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? shortText,
  }) async {
    await _client.from('quiz_answers').upsert({
      'attempt_id': attemptId,
      'question_id': questionId,
      'selected_option_id': selectedOptionId,
      'short_text': shortText,
    }, onConflict: 'attempt_id,question_id');
  }

  Future<QuizAttempt> submitAttempt(String attemptId) async {
    final updated = await _client
        .rpc('submit_quiz_attempt', params: {'p_attempt_id': attemptId})
        .single();
    return QuizAttempt.fromJson(updated);
  }

  Future<List<Map<String, dynamic>>> getAnswersForAttempt(
    String attemptId,
  ) async {
    final answersData = await _client
        .from('quiz_answers')
        .select()
        .eq('attempt_id', attemptId);
    final answers = (answersData as List).cast<Map<String, dynamic>>();

    if (answers.isEmpty) return [];

    final attemptData = await _client
        .from('quiz_attempts')
        .select('quiz_id')
        .eq('id', attemptId)
        .single();
    final quizId = attemptData['quiz_id'] as String;

    final questions = await getQuestions(quizId);

    final questionIds = questions.map((q) => q.id).toList();
    List<QuizOption> allOptions = [];
    if (questionIds.isNotEmpty) {
      final optData = await _client
          .from('quiz_options')
          .select()
          .inFilter('question_id', questionIds)
          .order('position');
      allOptions = (optData as List)
          .cast<Map<String, dynamic>>()
          .map(QuizOption.fromJson)
          .toList();
    }

    final optionsByQuestion = <String, List<QuizOption>>{};
    for (final opt in allOptions) {
      optionsByQuestion.putIfAbsent(opt.questionId, () => []).add(opt);
    }

    final answerByQuestion = <String, Map<String, dynamic>>{
      for (final a in answers) a['question_id'] as String: a,
    };

    final result = <Map<String, dynamic>>[];
    for (final question in questions) {
      final answer = answerByQuestion[question.id];
      final opts = optionsByQuestion[question.id] ?? [];
      final selectedOptionId = answer?['selected_option_id'] as String?;
      final shortText = answer?['short_text'] as String?;

      bool isCorrect = false;
      double pointsEarned = 0;
      if (question.type == QuizQuestionType.mcq && selectedOptionId != null) {
        final selected = opts
            .where((o) => o.id == selectedOptionId)
            .firstOrNull;
        isCorrect = selected?.isCorrect ?? false;
        pointsEarned = isCorrect ? question.points.toDouble() : 0;
      }

      result.add({
        'question': question,
        'options': opts,
        'selected_option_id': selectedOptionId,
        'short_text': shortText,
        'is_correct': isCorrect,
        'points_earned': pointsEarned,
      });
    }
    return result;
  }
}
