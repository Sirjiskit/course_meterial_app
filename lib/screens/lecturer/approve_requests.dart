import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/services/course_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PendingRegistrationsScreen extends StatelessWidget {
  const PendingRegistrationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final _db = FirebaseFirestore.instance;
    final user = FirebaseAuth.instance.currentUser;
    final lecturerId = user?.uid;

    if (lecturerId == null) {
      return const Scaffold(
        body: Center(child: Text("You must be logged in to view approvals.")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        title: const Text('Pending Approvals'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection('course_registrations')
            .where('status', isEqualTo: 'pending')
            .where('lecturerId', isEqualTo: lecturerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (snapshot.hasError) {
            return _buildErrorState(
              context,
              "Failed to load pending approvals",
            );
          }

          final regs = snapshot.data?.docs ?? [];
          if (regs.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: regs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final reg = regs[index];
              final studentId = reg['studentId'];
              final courseId = reg['courseId'];

              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.pending, color: Colors.orange, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FutureBuilder<Map<String, String>>(
                          future: _fetchStudentAndCourseData(
                            _db,
                            studentId,
                            courseId,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const LinearProgressIndicator();
                            }

                            if (snapshot.hasError) {
                              return const Text("Failed to load data");
                            }

                            final data = snapshot.data!;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['studentName'] ?? 'Unknown Student',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  data['courseTitle'] ?? 'Unknown Course',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () async {
                          final confirmed = await _showConfirmDialog(context);
                          if (confirmed) {
                            await CourseService().approveRegistration(reg.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Registration approved"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                        child: const Text("Approve"),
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

  /// Fetch student displayName and course title
  Future<Map<String, String>> _fetchStudentAndCourseData(
    FirebaseFirestore db,
    String studentId,
    String courseId,
  ) async {
    final studentSnap = await db.collection('users').doc(studentId).get();
    final courseSnap = await db.collection('courses').doc(courseId).get();

    return {
      'studentName': studentSnap.data()?['displayName'] ?? 'Unknown Student',
      'courseTitle': courseSnap.data()?['title'] ?? 'Unknown Course',
    };
  }

  /// Loading state
  Widget _buildLoadingState() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text("Loading pending approvals..."),
      ],
    ),
  );

  /// Empty state when no approvals exist
  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        Text(
          "No pending approvals",
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
        ),
      ],
    ),
  );

  /// Error state
  Widget _buildErrorState(BuildContext context, String message) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
        const SizedBox(height: 12),
        Text(
          message,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  /// Confirmation dialog before approving
  Future<bool> _showConfirmDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Approve Registration"),
            content: const Text(
              "Are you sure you want to approve this course registration?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Approve"),
              ),
            ],
          ),
        ) ??
        false;
  }
}
