class StudyMaterial {
  final String? id;
  final String title;
  final String description;
  final String classId;
  final String? fileUrl;
  final DateTime uploadedAt;
  final String? assignedBy;

  StudyMaterial({
    this.id,
    required this.title,
    required this.description,
    required this.classId,
    this.fileUrl,
    DateTime? uploadedAt,
    this.assignedBy,
  }) : uploadedAt = uploadedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'title': title,
    'description': description,
    'classid': classId,
    'fileurl': fileUrl,
    'uploadedat': uploadedAt.toIso8601String(),
    'assignedby': assignedBy,
  };

  factory StudyMaterial.fromJson(Map<String, dynamic> json) => StudyMaterial(
    id: json['id'] as String?,
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    classId: json['classid'] as String? ?? '',
    fileUrl: json['fileurl'] as String?,
    uploadedAt: json['uploadedat'] != null
        ? DateTime.parse(json['uploadedat'])
        : DateTime.now(),
    assignedBy: json['assignedby'] as String?,
  );
}
