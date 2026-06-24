class Question {
  final String id;
  final String classId;
  final String authorEmail;
  final String question;
  final DateTime askedAt;
  final List<Reply> replies;

  Question({
    required this.id,
    required this.classId,
    required this.authorEmail,
    required this.question,
    DateTime? askedAt,
    List<Reply>? replies,
  }) : askedAt = askedAt ?? DateTime.now(),
       replies = replies ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'classid': classId,
    'authoremail': authorEmail,
    'question': question,
    'askedat': askedAt.toIso8601String(),
    'replies': replies.map((r) => r.toJson()).toList(),
  };

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String? ?? '',
    classId: json['classid'] as String? ?? json['classId'] as String? ?? '',
    authorEmail:
        json['authoremail'] as String? ?? json['authorEmail'] as String? ?? '',
    question: json['question'] as String? ?? '',
    askedAt: json['askedat'] != null
        ? DateTime.parse(json['askedat'])
        : (json['askedAt'] != null ? DateTime.parse(json['askedAt']) : null),
    replies:
        (json['replies'] as List<dynamic>?)
            ?.map((r) => Reply.fromJson(r as Map<String, dynamic>))
            .toList() ??
        [],
  );
}

class Reply {
  final String id;
  final String authorEmail;
  final String reply;
  final DateTime repliedAt;

  Reply({
    required this.id,
    required this.authorEmail,
    required this.reply,
    DateTime? repliedAt,
  }) : repliedAt = repliedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'authoremail': authorEmail,
    'reply': reply,
    'repliedat': repliedAt.toIso8601String(),
  };

  factory Reply.fromJson(Map<String, dynamic> json) => Reply(
    id: json['id'] as String? ?? '',
    authorEmail:
        json['authoremail'] as String? ?? json['authorEmail'] as String? ?? '',
    reply: json['reply'] as String? ?? '',
    repliedAt: json['repliedat'] != null
        ? DateTime.parse(json['repliedat'])
        : (json['repliedAt'] != null
              ? DateTime.parse(json['repliedAt'])
              : null),
  );
}
