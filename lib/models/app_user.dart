class AppUser {
  final String id;
  final String email;
  final String? name;
  final String? fullName;
  final String? studentId;
  final String? role;
  final String? avatarUrl;
  final String? bio;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.email,
    this.name,
    this.fullName,
    this.studentId,
    this.role,
    this.avatarUrl,
    this.bio,
    required this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String?,
      fullName: json['full_name'] as String?,
      studentId: json['student_id'] as String?,
      role: json['role'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'full_name': fullName,
      'student_id': studentId,
      'role': role,
      'avatar_url': avatarUrl,
      'bio': bio,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AppUser copyWith({
    String? name,
    String? fullName,
    String? studentId,
    String? role,
    String? avatarUrl,
    String? bio,
  }) {
    return AppUser(
      id: id,
      email: email,
      name: name ?? this.name,
      fullName: fullName ?? this.fullName,
      studentId: studentId ?? this.studentId,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      createdAt: createdAt,
    );
  }
}
