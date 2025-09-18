import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/services/course_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StudentCourseRegistrationScreen extends StatefulWidget {
  const StudentCourseRegistrationScreen({super.key});

  @override
  State<StudentCourseRegistrationScreen> createState() =>
      _StudentCourseRegistrationScreenState();
}

class _StudentCourseRegistrationScreenState
    extends State<StudentCourseRegistrationScreen> {
  final _courseService = CourseService();
  final _auth = FirebaseAuth.instance;

  /// This will store a random key that we can update to force FutureBuilder to reload
  int _refreshKey = 0;

  void _refresh() {
    setState(() {
      _refreshKey++; // triggers FutureBuilder to re-run
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        title: const Text('Register for Courses'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (snapshot.hasError) {
            return _buildErrorState(
              context,
              "Failed to load courses",
              onRetry: _refresh,
            );
          }

          final courses = snapshot.data?.docs ?? [];

          if (courses.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: courses.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = courses[index];
              final courseId = doc.id;
              final course = doc.data() as Map<String, dynamic>;

              return Card(
                elevation: 3,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course['title'],
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        course['description'] ?? 'No description provided',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FutureBuilder<String?>(
                          key: ValueKey("${courseId}_$_refreshKey"),
                          future: _courseService.getRegistrationStatus(
                            courseId,
                            _auth.currentUser!.uid,
                          ),
                          builder: (context, statusSnapshot) {
                            if (statusSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              );
                            }

                            if (statusSnapshot.hasError) {
                              return _buildStatusChip(
                                label: "Error",
                                color: Colors.redAccent,
                                icon: Icons.error,
                              );
                            }

                            final status = statusSnapshot.data;

                            if (status == null) {
                              return ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () async {
                                  try {
                                    await _courseService.registerStudent(
                                      courseId,
                                      _auth.currentUser!.uid,
                                      course['lecturerId'],
                                    );
                                    _refresh(); // 🔥 trigger rebuild so status updates
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Registration request sent',
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Failed to register: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Register'),
                              );
                            }

                            switch (status) {
                              case 'pending':
                                return _buildStatusChip(
                                  label: "Pending",
                                  color: Colors.orange,
                                  icon: Icons.hourglass_top,
                                );
                              case 'approved':
                                return _buildStatusChip(
                                  label: "Approved",
                                  color: Colors.green,
                                  icon: Icons.check_circle,
                                );
                              default:
                                return _buildStatusChip(
                                  label: "Unknown",
                                  color: Colors.grey,
                                  icon: Icons.help_outline,
                                );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text('Loading courses...'),
      ],
    ),
  );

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

  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.menu_book_outlined, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        Text(
          "No courses available yet",
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
        ),
      ],
    ),
  );

  Widget _buildStatusChip({
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Chip(
      avatar: Icon(icon, color: Colors.white, size: 18),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}
