class UserProfile {
  const UserProfile({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    this.department,
    this.instructorId,
  });

  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String? department;
  final String? instructorId;

  bool get isAdmin => role == 'admin';
  bool get isInstructor => role == 'instructor';
  bool get isIntern => role == 'intern';

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        userId: json['userId'] as String,
        email: json['email'] as String,
        fullName: (json['fullName'] as String?) ?? (json['email'] as String),
        role: json['role'] as String,
        department: json['department'] as String?,
        instructorId: json['instructorId'] as String?,
      );
}
