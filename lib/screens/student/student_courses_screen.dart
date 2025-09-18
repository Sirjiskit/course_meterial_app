import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/models/course_model.dart';
import 'package:course_app/screens/student/course_detail.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StudentCoursesScreen extends StatelessWidget {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  StudentCoursesScreen({super.key});

  Stream<List<Course>> _getRegisteredCourses() {
    final uid = _auth.currentUser!.uid;
    return _db
        .collection('course_registrations')
        .where('studentId', isEqualTo: uid)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .asyncMap((snapshot) async {
          final courseIds = snapshot.docs
              .map((doc) => doc['courseId'])
              .toList();
          if (courseIds.isEmpty) return [];

          final coursesSnap = await _db
              .collection('courses')
              .where(FieldPath.documentId, whereIn: courseIds)
              .get();

          return coursesSnap.docs.map((d) => Course.fromFirestore(d)).toList();
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text("My Courses"),
      ),
      body: StreamBuilder<List<Course>>(
        stream: _getRegisteredCourses(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (snapshot.hasError) {
            return _buildErrorState(
              context,
              "Failed to load your courses",
              onRetry: () {}, // StreamBuilder auto-refreshes
            );
          }

          final courses = snapshot.data ?? [];
          if (courses.isEmpty) return _buildEmptyState();

          return RefreshIndicator(
            onRefresh: () async {
              // Stream auto-refreshes, just delay for pull-to-refresh animation
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: courses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final c = courses[index];
                return _buildCourseCard(context, c);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildCourseCard(BuildContext context, Course c) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          c.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            c.description.isNotEmpty
                ? c.description
                : "No description available",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StudentCourseDetailScreen(course: c),
            ),
          );
        },
      ),
    );
  }

  /// Loading state
  Widget _buildLoadingState() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text("Loading your courses..."),
      ],
    ),
  );

  /// Error state
  Widget _buildErrorState(
    BuildContext context,
    String message, {
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text("Retry"),
          ),
        ],
      ),
    );
  }

  /// Empty state widget
  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.menu_book, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        Text(
          "You haven't registered for any course yet",
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
