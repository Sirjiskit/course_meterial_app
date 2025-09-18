import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String role; // 'student' | 'lecturer'
  final String? studentId; // only for students
  final String? staffId; // only for lecturers
  final Timestamp createdAt;

  AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.role,
    this.studentId,
    this.staffId,
    required this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json, String uid) {
    return AppUser(
      uid: uid,
      displayName: json['displayName'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'student',
      studentId: json['studentId'],
      staffId: json['staffId'],
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'displayName': displayName,
      'email': email,
      'role': role,
      'studentId': studentId,
      'staffId': staffId,
      'createdAt': createdAt,
    };
  }
}
