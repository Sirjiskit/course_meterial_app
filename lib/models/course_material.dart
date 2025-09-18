// lib/models/course_material.dart
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

part 'course_material.g.dart';

@HiveType(typeId: 0)
class CourseMaterial extends HiveObject {
  @HiveField(0)
  String id; // Firestore doc id

  @HiveField(1)
  String courseId;

  @HiveField(2)
  String title;

  @HiveField(3)
  String fileBase64; // ✅ store file as Base64 instead of URL

  @HiveField(4)
  String fileName;

  @HiveField(5)
  String fileExtension;

  @HiveField(6)
  String fileSizeKB;

  @HiveField(7)
  DateTime uploadedAt;

  @HiveField(8)
  String? localPath; // optional path if saved locally

  CourseMaterial({
    required this.id,
    required this.courseId,
    required this.title,
    required this.fileBase64,
    required this.fileName,
    required this.fileExtension,
    required this.fileSizeKB,
    required this.uploadedAt,
    this.localPath,
  });

  /// Create from Firestore document data
  factory CourseMaterial.fromMap(String id, Map<String, dynamic> data) {
    // uploadedAt in Firestore is usually a Timestamp
    DateTime uploadedAt;
    final uploadedRaw = data['uploadedAt'] ?? data['uploaded_at'];
    if (uploadedRaw is Timestamp) {
      uploadedAt = uploadedRaw.toDate();
    } else if (uploadedRaw is String) {
      uploadedAt = DateTime.tryParse(uploadedRaw) ?? DateTime.now();
    } else {
      uploadedAt = DateTime.now();
    }

    return CourseMaterial(
      id: id,
      courseId: data['courseId'] ?? data['course_id'] ?? '',
      title: data['title'] ?? '',
      fileBase64: data['fileBase64'] ?? '',
      fileName: data['fileName'] ?? '',
      fileExtension: data['fileExtension'] ?? '',
      fileSizeKB: data['fileSizeKB'] ?? '0',
      uploadedAt: uploadedAt,
      localPath: data['localPath'],
    );
  }

  /// Convert to map (if you need to write to Firestore)
  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'title': title,
      'fileBase64': fileBase64,
      'fileName': fileName,
      'fileExtension': fileExtension,
      'fileSizeKB': fileSizeKB,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'localPath': localPath,
    };
  }
}
