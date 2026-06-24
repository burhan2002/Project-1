import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/classroom.dart';
import 'dart:math';
import 'package:uuid/uuid.dart';
import '../models/app_user.dart';

class AlreadyMemberException implements Exception {
  final String message;
  AlreadyMemberException([
    this.message = 'You are already a member of this classroom.',
  ]);
  @override
  String toString() => message;
}

class ClassService {
  static final Logger _logger = Logger();
  final SupabaseClient _client = Supabase.instance.client;

  static const String _classroomsTable = 'classrooms';
  static const String _membersTable = 'classroom_members';

  String get _table => _classroomsTable;
  String get _enrollmentsTable => _membersTable;

  Future<List<Classroom>> getAll() async {
    final data = await _client.from(_table).select();
    final result = (data as List).map((e) => Classroom.fromJson(e)).toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<Classroom>> getByOwner(String ownerEmail) async {
    final data = await _client
        .from(_table)
        .select()
        .eq('owneremail', ownerEmail);

    final result = (data as List).map((e) => Classroom.fromJson(e)).toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<Classroom>> getStudentClassrooms(String userId) async {
    final data = await _client
        .from(_membersTable)
        .select('classrooms(*)')
        .eq('user_id', userId);

    if (data.isEmpty) return [];

    final classrooms = <String, Classroom>{};

    for (final row in data) {
      final cls = Classroom.fromJson(row['classrooms']);
      classrooms[cls.id] = cls;
    }

    final result = classrooms.values.toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<Classroom>> getEnrolledClassrooms(
    String userId,
    String email,
  ) async {
    final emailLower = email.trim().toLowerCase();

    final enrollments = await _client
        .from(_enrollmentsTable)
        .select('classroom_id')
        .or('user_id.eq.$userId,studentemail.eq.$emailLower');

    if (enrollments.isEmpty) return [];

    final classroomIds = enrollments
        .map((e) => e['classroom_id'] as String)
        .where((id) => id.isNotEmpty)
        .toList();

    if (classroomIds.isEmpty) return [];

    final data = await _client
        .from(_table)
        .select()
        .inFilter('id', classroomIds);

    final classrooms = <String, Classroom>{};
    for (final row in data) {
      final cls = Classroom.fromJson(row);
      classrooms[cls.id] = cls;
    }

    final result = classrooms.values.toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<Classroom>> getEnrolledClassroomsByEmail(String email) async {
    final emailLower = email.trim().toLowerCase();
    final enrollments = await _client
        .from(_enrollmentsTable)
        .select('classroom_id')
        .eq('studentemail', emailLower);

    if (enrollments.isEmpty) return [];

    final classrooms = <String, Classroom>{};

    for (final e in enrollments) {
      final classroomId = e['classroom_id'] as String?;
      if (classroomId == null || classroomId.isEmpty) continue;
      final data = await _client
          .from(_table)
          .select()
          .eq('id', classroomId)
          .maybeSingle();
      if (data != null) {
        final cls = Classroom.fromJson(data);
        classrooms[cls.id] = cls;
      }
    }

    final result = classrooms.values.toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<Map<String, dynamic>>> getEnrollmentsByStudentEmail(
    String email,
  ) async {
    final data = await _client
        .from(_enrollmentsTable)
        .select()
        .eq('studentemail', email);

    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<String>> getEnrolledStudents(String classroomId) async {
    final emails = <String>{};

    try {
      final members = await _client
          .from(_enrollmentsTable)
          .select('user_id, studentemail')
          .eq('classroom_id', classroomId)
          .eq('role', 'student');

      final memberRows = (members as List).cast<Map<String, dynamic>>();

      emails.addAll(
        memberRows
            .map(
              (row) =>
                  (row['studentemail'] as String?)?.trim().toLowerCase() ?? '',
            )
            .where((email) => email.isNotEmpty),
      );

      final userIds = memberRows
          .map((row) => row['user_id'] as String?)
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toList();

      if (userIds.isNotEmpty) {
        final users = await _client
            .from('app_users')
            .select('email')
            .inFilter('id', userIds);

        emails.addAll(
          (users as List)
              .map(
                (row) => (row['email'] as String?)?.trim().toLowerCase() ?? '',
              )
              .where((email) => email.isNotEmpty),
        );
      }
    } catch (_) {}

    try {
      final classroom = await _client
          .from(_table)
          .select('students')
          .eq('id', classroomId)
          .maybeSingle();

      final rawStudents = classroom?['students'];
      emails.addAll(_parseStudentEmails(rawStudents));
    } catch (_) {}

    return emails.toList()..sort();
  }

  Future<List<String>> getEnrolledStudentUserIds(String classroomId) async {
    final members = await _client
        .from(_enrollmentsTable)
        .select('user_id')
        .eq('classroom_id', classroomId)
        .eq('role', 'student');

    return (members as List)
        .map((row) => row['user_id'] as String?)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toList();
  }

  Future<Map<String, String>> getEnrolledStudentIdsMap(
    String classroomId,
  ) async {
    final map = <String, String>{};
    try {
      final members = await _client
          .from(_enrollmentsTable)
          .select('studentemail, student_id')
          .eq('classroom_id', classroomId);

      for (final row in members as List) {
        final email = (row['studentemail'] as String?)?.trim().toLowerCase();
        final studentId = (row['student_id'] as String?)?.trim();
        if (email != null &&
            email.isNotEmpty &&
            studentId != null &&
            studentId.isNotEmpty) {
          map[email] = studentId;
        }
      }
    } catch (_) {}
    return map;
  }

  Future<List<AppUser>> getEnrolledStudentProfiles(String classroomId) async {
    final emails = await getEnrolledStudents(classroomId);
    if (emails.isEmpty) return [];

    List<AppUser> fetchedProfiles = [];
    Set<String> fetchedEmails = {};

    try {
      final data = await _client
          .from('app_users')
          .select()
          .inFilter('email', emails);

      fetchedProfiles = (data as List).map((e) => AppUser.fromJson(e)).toList();
      fetchedEmails = fetchedProfiles
          .map((p) => p.email.trim().toLowerCase())
          .toSet();
    } catch (e) {
      print('[ERROR] Failed to fetch student profiles: $e');
    }

    final List<AppUser> allProfiles = List.from(fetchedProfiles);
    for (final email in emails) {
      final normalizedEmail = email.trim().toLowerCase();
      if (!fetchedEmails.contains(normalizedEmail)) {
        allProfiles.add(
          AppUser(
            id: 'unregistered_$normalizedEmail',
            email: normalizedEmail,
            createdAt: DateTime.now(),
          ),
        );
      }
    }

    allProfiles.sort(
      (a, b) => (a.name ?? a.email).compareTo(b.name ?? b.email),
    );
    return allProfiles;
  }

  Future<String?> getTeacherUserId(String classroomId) async {
    final member = await _client
        .from(_enrollmentsTable)
        .select('user_id')
        .eq('classroom_id', classroomId)
        .eq('role', 'teacher')
        .maybeSingle();

    return member?['user_id'] as String?;
  }

  static const _classCodeLength = 8;
  static const _chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  static final _random = Random.secure();

  static String generateClassCode({int length = _classCodeLength}) {
    return List.generate(
      length,
      (_) => _chars[_random.nextInt(_chars.length)],
    ).join();
  }

  Future<String> generateUniqueClassCode() async {
    final data = await _client.from(_table).select('classcode');

    final existingCodes = (data as List)
        .map((e) => (e['classcode'] as String).toUpperCase())
        .toSet();

    String code;
    do {
      code = generateClassCode();
    } while (existingCodes.contains(code.toUpperCase()));

    return code;
  }

  Future<void> addClass(Classroom c) async {
    await _client.from(_table).insert(c.toJson());
  }

  Future<Classroom?> getById(String id) async {
    final data = await _client.from(_table).select().eq('id', id).maybeSingle();

    return data == null ? null : Classroom.fromJson(data);
  }

  Future<Classroom?> getByClassCode(String code) async {
    final normalizedCode = code.trim().toLowerCase();
    final data = await _client
        .from(_table)
        .select()
        .ilike('classcode', normalizedCode)
        .maybeSingle();

    return data == null ? null : Classroom.fromJson(data);
  }

  Future<void> updateClass(Classroom c) async {
    await _client.from(_table).update(c.toJson()).eq('id', c.id);
  }

  Future<Classroom> createClassroom({
    required String name,
    required String ownerEmail,
    String description = '',
    String section = '',
  }) async {
    final uuid = Uuid();

    final classroom = Classroom(
      id: uuid.v4(),
      name: name,
      ownerEmail: ownerEmail,
      classCode: await generateUniqueClassCode(),
      description: description,
      section: section,
      students: [],
      createdAt: DateTime.now(),
    );

    await addClass(classroom);

    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId?.isNotEmpty == true) {
      try {
        await _client.from(_enrollmentsTable).upsert({
          'classroom_id': classroom.id,
          'user_id': currentUserId,
          'role': 'teacher',
          'joined_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
    }

    return classroom;
  }

  Future<void> ensureTeacherMembership(String classroomId) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) return;

    try {
      final classroom = await getById(classroomId);
      if (classroom == null) return;

      final userEmail = currentUser.email?.trim().toLowerCase();
      final ownerEmail = classroom.ownerEmail.trim().toLowerCase();

      if (userEmail == ownerEmail) {
        await _client.from(_enrollmentsTable).upsert({
          'classroom_id': classroomId,
          'user_id': currentUser.id,
          'role': 'teacher',
          'joined_at': DateTime.now().toIso8601String(),
        });
        _logger.d(
          'Successfully ensured teacher membership for owner in classroom $classroomId',
        );
      }
    } catch (e) {
      _logger.e('Failed to ensure teacher membership for owner: $e');
    }
  }

  Future<Classroom?> joinClassroom(
    String classCode,
    String userId,
    String studentEmail,
    String studentId,
  ) async {
    _logger.d(
      '[DEBUG] joinClassroom called with classCode: $classCode, userId: $userId, studentEmail: $studentEmail',
    );
    final classroom = await getByClassCode(classCode);
    if (classroom == null) {
      _logger.w('[DEBUG] Classroom not found for code: $classCode');
      return null;
    }

    final email = studentEmail.trim().toLowerCase();
    if (email.isEmpty) {
      _logger.w('[DEBUG] Student email is empty');
      throw Exception('Student email cannot be empty when joining classroom.');
    }

    try {
      final upsertResponse = await _client.from(_enrollmentsTable).upsert({
        'classroom_id': classroom.id,
        'user_id': userId,
        'studentemail': email,
        'student_id': studentId,
        'role': 'student',
        'joined_at': DateTime.now().toIso8601String(),
      });
      _logger.d('[DEBUG] Upsert response: $upsertResponse');
    } on PostgrestException catch (e) {
      if (e.message.contains('duplicate key value') &&
          e.message.contains('classroom_members_user_id_classroom_id_key')) {
        throw AlreadyMemberException();
      }
      rethrow;
    }

    if (!classroom.students.contains(email)) {
      final updatedStudents = List<String>.from(classroom.students)..add(email);

      final updateResponse = await _client
          .from(_table)
          .update({'students': updatedStudents})
          .eq('id', classroom.id);
      _logger.d('[DEBUG] Update students response: $updateResponse');

      return Classroom(
        id: classroom.id,
        name: classroom.name,
        ownerEmail: classroom.ownerEmail,
        classCode: classroom.classCode,
        description: classroom.description,
        section: classroom.section,
        students: updatedStudents,
        createdAt: classroom.createdAt,
      );
    }

    return classroom;
  }

  Future<void> removeStudent(String classroomId, String studentEmail) async {
    final email = studentEmail.trim().toLowerCase();

    await _client
        .from(_enrollmentsTable)
        .delete()
        .eq('classroom_id', classroomId)
        .eq('studentemail', email);

    final classroom = await getById(classroomId);
    if (classroom != null) {
      final updatedStudents = List<String>.from(classroom.students)
        ..remove(email);
      await _client
          .from(_table)
          .update({'students': updatedStudents})
          .eq('id', classroomId);
    }
  }

  List<String> _parseStudentEmails(dynamic rawStudents) {
    if (rawStudents is List) {
      return rawStudents
          .map((entry) => entry.toString().trim().toLowerCase())
          .where((email) => email.isNotEmpty)
          .toList();
    }

    if (rawStudents is String) {
      final trimmed = rawStudents.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        final inner = trimmed.substring(1, trimmed.length - 1).trim();
        if (inner.isEmpty) return const [];

        return inner
            .split(',')
            .map(
              (entry) => entry.trim().replaceAll('"', '').replaceAll("'", ''),
            )
            .map((email) => email.toLowerCase())
            .where((email) => email.isNotEmpty)
            .toList();
      }
    }

    return const [];
  }
}
