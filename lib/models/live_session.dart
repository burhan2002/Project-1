class LiveSession {
  final String id;
  final String classroomId;
  final String roomName;
  final String startedBy;
  final bool isActive;
  final DateTime startedAt;
  final DateTime? endedAt;

  LiveSession({
    required this.id,
    required this.classroomId,
    required this.roomName,
    required this.startedBy,
    required this.isActive,
    required this.startedAt,
    this.endedAt,
  });

  factory LiveSession.fromJson(Map<String, dynamic> json) {
    return LiveSession(
      id: json['id'] as String,
      classroomId: json['classroom_id'] as String,
      roomName: json['room_name'] as String,
      startedBy: json['started_by'] as String,
      isActive: (json['is_active'] as bool?) ?? false,
      startedAt: DateTime.parse(json['started_at'] as String),
      endedAt: json['ended_at'] != null
          ? DateTime.parse(json['ended_at'] as String)
          : null,
    );
  }
}
