import 'package:cloud_firestore/cloud_firestore.dart';

class Course {
  final String courseId;
  final String title;
  final String description;
  final String lecturerId;
  final Timestamp createdAt;

  Course({
    required this.courseId,
    required this.title,
    required this.description,
    required this.lecturerId,
    required this.createdAt,
  });

  /// ✅ Creates Course from plain JSON + courseId
  factory Course.fromJson(Map<String, dynamic> json, String courseId) {
    return Course(
      courseId: courseId,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      lecturerId: json['lecturerId'] ?? '',
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }

  /// ✅ Creates Course directly from Firestore DocumentSnapshot
  factory Course.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Course.fromJson(data, doc.id);
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'lecturerId': lecturerId,
      'createdAt': createdAt,
    };
  }

  factory Course.fromFirestoreDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Course.fromJson(data, doc.id);
  }
}
