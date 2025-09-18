import 'package:cloud_firestore/cloud_firestore.dart';

class CourseRegistration {
  final String studentId; // doc id = studentUid
  final String status; // 'pending' | 'approved' | 'rejected'
  final Timestamp requestedAt;
  final Timestamp? approvedAt;
  final String? approvedBy;

  CourseRegistration({
    required this.studentId,
    required this.status,
    required this.requestedAt,
    this.approvedAt,
    this.approvedBy,
  });

  factory CourseRegistration.fromJson(
    Map<String, dynamic> json,
    String studentId,
  ) {
    return CourseRegistration(
      studentId: studentId,
      status: json['status'] ?? 'pending',
      requestedAt: json['requestedAt'] ?? Timestamp.now(),
      approvedAt: json['approvedAt'],
      approvedBy: json['approvedBy'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentId': studentId,
      'status': status,
      'requestedAt': requestedAt,
      'approvedAt': approvedAt,
      'approvedBy': approvedBy,
    };
  }
}
