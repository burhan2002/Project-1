class Classroom {
  final String id;
  final String name;
  final String ownerEmail;
  final String classCode;
  final List<String> students;
  final String description;
  final String section;
  final DateTime createdAt;

  Classroom({
    required this.id,
    required this.name,
    required this.ownerEmail,
    required this.classCode,
    List<String>? students,
    this.description = '',
    this.section = '',
    DateTime? createdAt,
  }) : students = students ?? [],
       createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'owneremail': ownerEmail,
    'classcode': classCode,
    'students': students,
    'description': description,
    'section': section,
    'createdat': createdAt.toIso8601String(),
  };

  factory Classroom.fromJson(Map<String, dynamic> json) {
    final rawStudents = json['students'];

    return Classroom(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      ownerEmail: json['owneremail'] as String? ?? '',
      classCode: json['classcode'] as String? ?? '',
      students: _parseStudents(rawStudents),
      description: json['description'] as String? ?? '',
      section: json['section'] as String? ?? '',
      createdAt: json['createdat'] != null
          ? DateTime.parse(json['createdat'] as String)
          : DateTime.now(),
    );
  }

  static List<String> _parseStudents(dynamic rawStudents) {
    if (rawStudents is List) {
      return rawStudents
          .map((e) => e.toString().trim().toLowerCase())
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
