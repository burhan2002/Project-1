class Homework {
  final String id;
  final String title;
  final String description;
  final String classId;
  final String assignedBy;
  final Map<String, dynamic>? instructions;
  final Map<String, dynamic>? attachments;
  final DateTime? deadline;
  final DateTime? createdAt;

  Homework({
    required this.id,
    required this.title,
    required this.description,
    required this.classId,
    required this.assignedBy,
    Map<String, dynamic>? instructions,
    Map<String, dynamic>? attachments,
    this.deadline,
    this.createdAt,
  }) : instructions = _validateMap(instructions, 'instructions'),
       attachments = _validateMap(attachments, 'attachments');

  static Map<String, dynamic>? _validateMap(dynamic value, String fieldName) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    throw ArgumentError(
      'Field "$fieldName" must be a Map<String, dynamic> or null.',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'classid': classId,
    'assignedby': assignedBy,
    'instructions': instructions,
    'attachments': attachments,
    'deadline': deadline?.toIso8601String(),
    'createdat': createdAt?.toIso8601String(),
  };

  factory Homework.fromJson(Map<String, dynamic> json) => Homework(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    classId: json['classid'] as String? ?? '',
    assignedBy: json['assignedby'] as String? ?? '',
    instructions: json['instructions'] is Map<String, dynamic>
        ? json['instructions'] as Map<String, dynamic>
        : null,
    attachments: json['attachments'] is Map<String, dynamic>
        ? json['attachments'] as Map<String, dynamic>
        : null,
    deadline: json['deadline'] != null
        ? DateTime.parse(json['deadline'])
        : null,
    createdAt: json['createdat'] != null
        ? DateTime.parse(json['createdat'])
        : null,
  );
}
