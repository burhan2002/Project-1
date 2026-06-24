class Notice {
  final String id;
  final String classId;
  final String content;
  final String authorEmail;
  final DateTime postedAt;

  Notice({
    required this.id,
    required this.classId,
    required this.content,
    required this.authorEmail,
    required this.postedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'classid': classId,
    'content': content,
    'authoremail': authorEmail,
    'postedat': postedAt.toIso8601String(),
  };

  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
    id: json['id'] as String,
    classId: json['classid'] as String,
    content: json['content'] as String,
    authorEmail: json['authoremail'] as String,
    postedAt: DateTime.parse(json['postedat'] as String),
  );
}
