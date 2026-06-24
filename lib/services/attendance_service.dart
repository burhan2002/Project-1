import 'package:supabase_flutter/supabase_flutter.dart';

class AttendanceStudentRow {
  final String userId;
  final String studentId;
  final String? email;

  AttendanceStudentRow({
    required this.userId,
    required this.studentId,
    this.email,
  });

  factory AttendanceStudentRow.fromJson(Map<String, dynamic> json) {
    return AttendanceStudentRow(
      userId: (json['user_id'] as String?) ?? '',
      studentId: (json['student_id'] as String?) ?? '',
      email: (json['studentemail'] as String?) ?? (json['email'] as String?),
    );
  }
}

class AttendanceStudentSummary {
  final String userId;
  final String studentId;
  final String? email;
  final int totalClasses;
  final int totalPresent;
  final double presentPercent;

  AttendanceStudentSummary({
    required this.userId,
    required this.studentId,
    this.email,
    required this.totalClasses,
    required this.totalPresent,
    required this.presentPercent,
  });

  factory AttendanceStudentSummary.fromJson(Map<String, dynamic> json) {
    final totalClasses = (json['total_classes'] as num?)?.toInt() ?? 0;
    final totalPresent = (json['total_present'] as num?)?.toInt() ?? 0;
    final presentPercent = (json['present_percent'] as num?)?.toDouble() ?? 0.0;
    return AttendanceStudentSummary(
      userId: (json['user_id'] as String?) ?? '',
      studentId: (json['student_id'] as String?) ?? '',
      email: (json['email'] as String?) ?? (json['studentemail'] as String?),
      totalClasses: totalClasses,
      totalPresent: totalPresent,
      presentPercent: presentPercent,
    );
  }
}

class AttendanceSession {
  final String id;
  final DateTime date;

  AttendanceSession({required this.id, required this.date});

  factory AttendanceSession.fromJson(Map<String, dynamic> json) {
    return AttendanceSession(
      id: json['id'] as String,
      date: DateTime.parse(json['session_date'] as String),
    );
  }

  String get dateLabel {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class AttendanceService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<AttendanceStudentRow>> getClassStudents(
    String classroomId,
  ) async {
    final data = await _client
        .from('classroom_members')
        .select('user_id, student_id, studentemail')
        .eq('classroom_id', classroomId)
        .eq('role', 'student');

    final rows = (data as List).cast<Map<String, dynamic>>();
    final students = rows.map(AttendanceStudentRow.fromJson).toList();
    students.sort((a, b) => a.studentId.compareTo(b.studentId));
    return students;
  }

  Future<String?> getSessionByDate({
    required String classroomId,
    required DateTime date,
  }) async {
    final sessionDate = DateTime(date.year, date.month, date.day);
    final resp = await _client
        .from('attendance_sessions')
        .select('id')
        .eq('classroom_id', classroomId)
        .eq('session_date', sessionDate.toIso8601String().substring(0, 10))
        .maybeSingle();
    return resp?['id'] as String?;
  }

  Future<String> upsertSession({
    required String classroomId,
    required DateTime date,
  }) async {
    final sessionDate = DateTime(date.year, date.month, date.day);

    final existing = await _client
        .from('attendance_sessions')
        .select('id')
        .eq('classroom_id', classroomId)
        .eq('session_date', sessionDate.toIso8601String().substring(0, 10))
        .maybeSingle();

    if (existing != null && (existing['id'] as String?)?.isNotEmpty == true) {
      return existing['id'] as String;
    }

    final inserted = await _client
        .from('attendance_sessions')
        .insert({
          'classroom_id': classroomId,
          'session_date': sessionDate.toIso8601String().substring(0, 10),
          'created_by': _client.auth.currentUser?.id,
        })
        .select('id')
        .single();

    return inserted['id'] as String;
  }

  Future<List<AttendanceSession>> getAllSessions(String classroomId) async {
    final data = await _client
        .from('attendance_sessions')
        .select('id, session_date')
        .eq('classroom_id', classroomId)
        .order('session_date', ascending: true);

    final rows = (data as List).cast<Map<String, dynamic>>();
    return rows.map(AttendanceSession.fromJson).toList();
  }

  Future<void> deleteSession(String sessionId) async {
    await _client
        .from('attendance_entries')
        .delete()
        .eq('session_id', sessionId);
    await _client.from('attendance_sessions').delete().eq('id', sessionId);
  }

  Future<Map<String, bool>> getSessionAttendance(String sessionId) async {
    final data = await _client
        .from('attendance_entries')
        .select('student_user_id, present')
        .eq('session_id', sessionId);

    final rows = (data as List).cast<Map<String, dynamic>>();
    return {
      for (final r in rows)
        (r['student_user_id'] as String): (r['present'] as bool?) ?? false,
    };
  }

  Future<void> saveSessionAttendance({
    required String sessionId,
    required List<AttendanceStudentRow> students,
    required Map<String, bool> presentByUserId,
  }) async {
    final payload = students
        .where((s) => s.userId.isNotEmpty)
        .map(
          (s) => {
            'session_id': sessionId,
            'student_user_id': s.userId,
            'present': presentByUserId[s.userId] ?? false,
          },
        )
        .toList();

    if (payload.isEmpty) return;

    await _client
        .from('attendance_entries')
        .upsert(payload, onConflict: 'session_id,student_user_id');
  }

  Future<Map<String, Map<String, bool>>> getAllAttendanceEntries(
    String classroomId,
  ) async {
    final sessions = await getAllSessions(classroomId);
    if (sessions.isEmpty) return {};

    final sessionIds = sessions.map((s) => s.id).toList();

    final data = await _client
        .from('attendance_entries')
        .select('session_id, student_user_id, present')
        .inFilter('session_id', sessionIds);

    final rows = (data as List).cast<Map<String, dynamic>>();
    final result = <String, Map<String, bool>>{};
    for (final r in rows) {
      final uid = r['student_user_id'] as String;
      final sid = r['session_id'] as String;
      final present = (r['present'] as bool?) ?? false;
      result.putIfAbsent(uid, () => {})[sid] = present;
    }
    return result;
  }

  Future<List<AttendanceStudentSummary>> getClassAttendanceSummary(
    String classroomId,
  ) async {
    final data = await _client
        .from('attendance_student_summary')
        .select()
        .eq('classroom_id', classroomId);

    final rows = (data as List).cast<Map<String, dynamic>>();
    final summaries = rows.map(AttendanceStudentSummary.fromJson).toList();
    summaries.sort((a, b) => a.studentId.compareTo(b.studentId));
    return summaries;
  }

  Future<AttendanceStudentSummary?> getMyAttendanceSummary({
    required String classroomId,
    required String userId,
  }) async {
    final data = await _client
        .from('attendance_student_summary')
        .select()
        .eq('classroom_id', classroomId)
        .eq('user_id', userId)
        .maybeSingle();

    if (data == null) return null;
    return AttendanceStudentSummary.fromJson(data);
  }
}
