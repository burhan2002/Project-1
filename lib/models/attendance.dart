class AttendanceStudent {
  final String id;
  final String studentId;
  final String? name;
  final String classroomId;

  AttendanceStudent({
    required this.id,
    required this.studentId,
    required this.classroomId,
    this.name,
  });

  factory AttendanceStudent.fromJson(Map<String, dynamic> json) =>
      AttendanceStudent(
        id: json['id'] as String,
        studentId: json['student_id'] as String,
        classroomId: json['classroom_id'] as String,
        name: json['name'] as String?,
      );
}

class AttendanceDate {
  final String id;
  final String classroomId;
  final DateTime date;

  AttendanceDate({
    required this.id,
    required this.classroomId,
    required this.date,
  });

  factory AttendanceDate.fromJson(Map<String, dynamic> json) => AttendanceDate(
    id: json['id'] as String,
    classroomId: json['classroom_id'] as String,
    date: DateTime.parse(json['date'] as String),
  );
}

class AttendanceRecord {
  final String id;
  final String attendanceDateId;
  final String studentId;
  final bool present;

  AttendanceRecord({
    required this.id,
    required this.attendanceDateId,
    required this.studentId,
    required this.present,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      AttendanceRecord(
        id: json['id'] as String,
        attendanceDateId: json['attendance_date_id'] as String,
        studentId: json['student_id'] as String,
        present: json['present'] as bool,
      );
}
