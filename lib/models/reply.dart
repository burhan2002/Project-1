class Reply {
  final String id;
  final String questionId;
  final String authorEmail;
  final String reply;
  final DateTime repliedAt;

  Reply({
    required this.id,
    required this.questionId,
    required this.authorEmail,
    required this.reply,
    required this.repliedAt,
  });

  factory Reply.fromJson(Map<String, dynamic> json) {
    return Reply(
      id: json['id'],
      questionId: json['question_id'],
      authorEmail: json['author_email'],
      reply: json['reply'],
      repliedAt: DateTime.parse(json['replied_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question_id': questionId,
      'author_email': authorEmail,
      'reply': reply,
      'replied_at': repliedAt.toIso8601String(),
    };
  }
}
