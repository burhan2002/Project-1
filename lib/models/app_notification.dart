class AppNotification {
  final String id;
  final String recipientUserId;
  final String? classroomId;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime? readAt;

  AppNotification({
    required this.id,
    required this.recipientUserId,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.createdAt,
    this.classroomId,
    this.readAt,
  });

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as String?) ?? '',
      recipientUserId: (json['recipient_user_id'] as String?) ?? '',
      classroomId: json['classroom_id'] as String?,
      type: (json['type'] as String?) ?? 'generic',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      data:
          (json['data'] as Map?)?.cast<String, dynamic>() ??
          const <String, dynamic>{},
      createdAt: DateTime.parse(
        (json['created_at'] as String?) ?? DateTime.now().toIso8601String(),
      ),
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
    );
  }
}
