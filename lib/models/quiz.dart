class QuizForm {
  final String id;
  final String classroomId;
  final String title;
  final String description;
  final bool isPublished;
  final bool answersPublished;
  final DateTime? openAt;
  final DateTime? closeAt;
  final int? durationMinutes;
  final bool showScoreAfterSubmit;
  final bool marksheetPublished;
  final DateTime? createdAt;

  QuizForm({
    required this.id,
    required this.classroomId,
    required this.title,
    required this.description,
    required this.isPublished,
    required this.answersPublished,
    this.openAt,
    this.closeAt,
    this.durationMinutes,
    required this.showScoreAfterSubmit,
    required this.marksheetPublished,
    this.createdAt,
  });

  factory QuizForm.fromJson(Map<String, dynamic> json) {
    return QuizForm(
      id: (json['id'] as String?) ?? '',
      classroomId: (json['classroom_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      isPublished: (json['is_published'] as bool?) ?? false,
      answersPublished: (json['answers_published'] as bool?) ?? false,
      openAt: json['open_at'] == null
          ? null
          : DateTime.parse(json['open_at'] as String),
      closeAt: json['close_at'] == null
          ? null
          : DateTime.parse(json['close_at'] as String),
      durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
      showScoreAfterSubmit: (json['show_score_after_submit'] as bool?) ?? true,
      marksheetPublished: (json['marksheet_published'] as bool?) ?? false,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );
  }
}

enum QuizQuestionType { mcq, short }

class QuizQuestion {
  final String id;
  final String quizId;
  final int position;
  final QuizQuestionType type;
  final String prompt;
  final int points;
  final String? modelAnswer;

  QuizQuestion({
    required this.id,
    required this.quizId,
    required this.position,
    required this.type,
    required this.prompt,
    required this.points,
    this.modelAnswer,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final t = (json['type'] as String?) ?? 'mcq';
    return QuizQuestion(
      id: (json['id'] as String?) ?? '',
      quizId: (json['quiz_id'] as String?) ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
      type: t == 'short' ? QuizQuestionType.short : QuizQuestionType.mcq,
      prompt: (json['prompt'] as String?) ?? '',
      points: (json['points'] as num?)?.toInt() ?? 1,
      modelAnswer: (json['model_answer'] as String?),
    );
  }
}

class QuizOption {
  final String id;
  final String questionId;
  final int position;
  final String label;
  final bool isCorrect;

  QuizOption({
    required this.id,
    required this.questionId,
    required this.position,
    required this.label,
    required this.isCorrect,
  });

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      id: (json['id'] as String?) ?? '',
      questionId: (json['question_id'] as String?) ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
      label: (json['label'] as String?) ?? '',
      isCorrect: (json['is_correct'] as bool?) ?? false,
    );
  }
}

class QuizAttempt {
  final String id;
  final String quizId;
  final String studentUserId;
  final DateTime? startedAt;
  final DateTime? submittedAt;
  final double? score;
  final double? maxScore;

  QuizAttempt({
    required this.id,
    required this.quizId,
    required this.studentUserId,
    this.startedAt,
    this.submittedAt,
    this.score,
    this.maxScore,
  });

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      id: (json['id'] as String?) ?? '',
      quizId: (json['quiz_id'] as String?) ?? '',
      studentUserId: (json['student_user_id'] as String?) ?? '',
      startedAt: json['started_at'] == null
          ? null
          : DateTime.parse(json['started_at'] as String),
      submittedAt: json['submitted_at'] == null
          ? null
          : DateTime.parse(json['submitted_at'] as String),
      score: (json['score'] as num?)?.toDouble(),
      maxScore: (json['max_score'] as num?)?.toDouble(),
    );
  }
}
