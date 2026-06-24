class Submission {
  final String id;
  final String homeworkId;
  final String userId;
  final String studentEmail;
  final String? code;
  final String? document;
  final DateTime submittedAt;

  Submission({
    required this.id,
    required this.homeworkId,
    required this.userId,
    required this.studentEmail,
    this.code,
    this.document,
    DateTime? submittedAt,
  }) : submittedAt = submittedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'homeworkid': homeworkId,
    'userid': userId,
    'studentemail': studentEmail,
    'code': code,
    'document': document,
    'submittedat': submittedAt.toIso8601String(),
  };

  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
    id: json['id'] as String? ?? '',
    homeworkId:
        json['homeworkid'] as String? ?? json['homeworkId'] as String? ?? '',
    userId: json['userid'] as String? ?? json['userId'] as String? ?? '',
    studentEmail:
        json['studentemail'] as String? ??
        json['studentEmail'] as String? ??
        '',
    code: json['code'] as String?,
    document: json['document'] as String?,
    submittedAt: json['submittedat'] != null
        ? DateTime.parse(json['submittedat'])
        : (json['submittedAt'] != null
              ? DateTime.parse(json['submittedAt'])
              : null),
  );
}
