import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/live_session.dart';

class LiveSessionService {
  final _client = Supabase.instance.client;
  final _uuid = const Uuid();

  Future<LiveSession> startSession({
    required String classroomId,
    required String classCode,
    required String teacherEmail,
  }) async {
    final sanitized = classCode.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final suffix = DateTime.now().millisecondsSinceEpoch.toString().substring(
      7,
    );
    final roomName = 'LU$sanitized$suffix';

    final id = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    await _client.from('live_sessions').insert({
      'id': id,
      'classroom_id': classroomId,
      'room_name': roomName,
      'started_by': teacherEmail,
      'is_active': true,
      'started_at': now,
    });

    try {
      final classData = await _client
          .from('classrooms')
          .select('name, students')
          .eq('id', classroomId)
          .maybeSingle();

      final className = classData?['name'] ?? 'Class';
      final rawStudents = classData?['students'];
      final studentEmails = <String>[];
      if (rawStudents is List) {
        studentEmails.addAll(
          rawStudents
              .map((e) => e.toString().trim().toLowerCase())
              .where((e) => e.isNotEmpty),
        );
      }

      if (studentEmails.isNotEmpty) {
        final users = await _client
            .from('app_users')
            .select('id, email')
            .inFilter('email', studentEmails);

        final notifications = <Map<String, dynamic>>[];
        for (final user in users as List) {
          final userId = user['id'] as String?;
          if (userId != null && userId.isNotEmpty) {
            notifications.add({
              'recipient_user_id': userId,
              'type': 'live_class',
              'title': '🔴 Live Class Started — $className',
              'body': 'Your teacher has started a live class. Tap to join!',
              'classroom_id': classroomId,
            });
          }
        }
        if (notifications.isNotEmpty) {
          await _client.from('app_notifications').insert(notifications);
        }
      }
    } catch (_) {}

    return LiveSession(
      id: id,
      classroomId: classroomId,
      roomName: roomName,
      startedBy: teacherEmail,
      isActive: true,
      startedAt: DateTime.now(),
    );
  }

  Future<void> endSession(String sessionId) async {
    await _client
        .from('live_sessions')
        .update({
          'is_active': false,
          'ended_at': DateTime.now().toIso8601String(),
        })
        .eq('id', sessionId);
  }

  Future<LiveSession?> getActiveSession(String classroomId) async {
    final data = await _client
        .from('live_sessions')
        .select()
        .eq('classroom_id', classroomId)
        .eq('is_active', true)
        .order('started_at', ascending: false)
        .maybeSingle();
    if (data == null) return null;
    return LiveSession.fromJson(data);
  }

  RealtimeChannel subscribeToSession(
    String classroomId,
    void Function(LiveSession?) onUpdate,
  ) {
    return Supabase.instance.client
        .channel('live_sessions_$classroomId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'live_sessions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'classroom_id',
            value: classroomId,
          ),
          callback: (payload) async {
            final session = await getActiveSession(classroomId);
            onUpdate(session);
          },
        )
        .subscribe();
  }
}
