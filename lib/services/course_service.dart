import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/models/course_material.dart';
import 'package:course_app/services/cache_service.dart';
import 'package:file_picker/file_picker.dart';

class CourseService {
  final _db = FirebaseFirestore.instance;

  Future<String> createCourse(
    String title,
    String description,
    String lecturerId,
  ) async {
    final doc = await _db.collection('courses').add({
      'title': title,
      'description': description,
      'lecturerId': lecturerId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> deleteMaterial(String courseId, String materialId) async {
    await _db
        .collection('courses')
        .doc(courseId)
        .collection('materials')
        .doc(materialId)
        .delete();
  }

  Future<void> registerStudent(
    String courseId,
    String studentId,
    String lecturerId,
  ) async {
    await _db.collection('course_registrations').add({
      'courseId': courseId,
      'studentId': studentId,
      'lecturerId': lecturerId, // so lecturer can filter
      'status': 'pending',
      'registeredAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getRegistrationsForLecturer(String lecturerId) {
    return _db
        .collection('course_registrations')
        .where('lecturerId', isEqualTo: lecturerId)
        .snapshots();
  }

  Future<void> approveRegistration(String registrationId) async {
    await _db.collection('course_registrations').doc(registrationId).update({
      'status': 'approved',
    });
  }

  Future<String> uploadMaterial(
    String courseId,
    PlatformFile file,
    String title,
  ) async {
    if (file.path == null) throw Exception("File path is null. Cannot upload.");

    // 1️⃣ Read file bytes
    final fileBytes = await File(file.path!).readAsBytes();

    // 2️⃣ Convert to Base64
    final base64Data = base64Encode(fileBytes);

    // 3️⃣ Create metadata (file extension, size)
    final fileExtension = file.extension ?? 'unknown';
    final fileSizeKB = (fileBytes.length / 1024).toStringAsFixed(2);

    // 4️⃣ Store in Firestore
    final docRef = await _db
        .collection('courses')
        .doc(courseId)
        .collection('materials')
        .add({
          'courseId': courseId,
          'title': title,
          'fileName': file.name,
          'fileExtension': fileExtension,
          'fileSizeKB': fileSizeKB,
          'fileBase64': base64Data,
          'uploadedAt': FieldValue.serverTimestamp(),
        });

    return docRef.id; // Return Firestore document ID
  }

  // Stream of material snapshots for StreamBuilder
  Stream<QuerySnapshot<Map<String, dynamic>>> getMaterials(String courseId) {
    return _db
        .collection('courses')
        .doc(courseId)
        .collection('materials')
        .orderBy('uploadedAt', descending: true)
        .snapshots();
  }

  Stream<List<CourseMaterial>> getMaterialsWithCache(String courseId) {
    final cacheService = CacheService();
    final dbStream = _db
        .collection('courses')
        .doc(courseId)
        .collection('materials')
        .orderBy('uploadedAt', descending: true)
        .snapshots();

    return dbStream.map((snapshot) {
      final materials = snapshot.docs.map((doc) {
        return CourseMaterial.fromMap(doc.id, doc.data());
      }).toList();

      cacheService.saveMaterials(materials);
      return materials;
    });
  }

  Future<List<CourseMaterial>> loadFromCache(String courseId) async {
    return CacheService().getCachedMaterials(courseId);
  }

  Future<String?> getRegistrationStatus(
    String courseId,
    String studentId,
  ) async {
    final snapshot = await _db
        .collection('course_registrations')
        .where('courseId', isEqualTo: courseId)
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.first.data()['status'] as String?;
  }
}
