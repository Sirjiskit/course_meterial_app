import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/constants/logger.dart';
import 'package:course_app/models/course_material.dart';
import 'package:course_app/models/course_model.dart';
import 'package:course_app/services/course_service.dart';
import 'package:course_app/widgets/material_upload_dialog.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class LecturerCourseDetailScreen extends StatefulWidget {
  final Course course;

  const LecturerCourseDetailScreen({super.key, required this.course});

  @override
  State<LecturerCourseDetailScreen> createState() =>
      _LecturerCourseDetailScreenState();
}

class _LecturerCourseDetailScreenState
    extends State<LecturerCourseDetailScreen> {
  final _courseService = CourseService();
  bool _isUploading = false;

  Future<void> _handleUpload() async {
    final result = await showMaterialUploadSheet(context);

    if (result != null && result['file'] is PlatformFile) {
      final PlatformFile file = result['file'];
      final String title = result['title'];

      try {
        setState(() => _isUploading = true);
        await _courseService.uploadMaterial(
          widget.course.courseId,
          file,
          title,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Material uploaded successfully')),
          );
        }
      } catch (e) {
        logger.e('Upload failed: $e');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('❌ Upload failed: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _confirmDeleteMaterial(CourseMaterial material) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Material'),
        content: Text('Are you sure you want to delete "${material.title}"?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            child: const Text('Delete'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (shouldDelete ?? false) {
      await _courseService.deleteMaterial(widget.course.courseId, material.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('🗑 ${material.title} deleted')));
      }
    }
  }

  Future<void> _confirmApproveRegistration(String docId) async {
    final shouldApprove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Registration'),
        content: const Text(
          'Are you sure you want to approve this student’s registration?',
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            child: const Text('Approve'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (shouldApprove ?? false) {
      await _courseService.approveRegistration(docId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Registration approved')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: Text(course.title)),
          floatingActionButton: FloatingActionButton(
            onPressed: _handleUpload,
            child: const Icon(Icons.upload_file),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Course Info
                Text(course.description, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 24),

                /// Registered Students
                _buildSectionTitle("Registered Students"),
                _buildRegisteredStudents(course.lecturerId),

                const SizedBox(height: 24),
                _buildSectionTitle("Materials"),
                _buildCourseMaterials(course.courseId),
              ],
            ),
          ),
        ),

        /// Loading overlay
        if (_isUploading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildRegisteredStudents(String lecturerId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _courseService.getRegistrationsForLecturer(lecturerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.person_off_outlined,
            message: "No students registered yet.",
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text(data['studentName'] ?? 'Unknown'),
                subtitle: Text("Status: ${data['status']}"),
                trailing: data['status'] == 'pending'
                    ? IconButton(
                        icon: const Icon(Icons.check),
                        onPressed: () => _confirmApproveRegistration(doc.id),
                      )
                    : const Icon(Icons.check_circle, color: Colors.green),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildCourseMaterials(String courseId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _courseService.getMaterials(courseId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.folder_open,
            message: "No materials uploaded yet.",
          );
        }

        return Column(
          children: docs.map((doc) {
            final material = CourseMaterial.fromMap(doc.id, doc.data());
            return Card(
              child: ListTile(
                leading: const Icon(Icons.insert_drive_file),
                title: Text(material.title),
                subtitle: Text(
                  '${material.fileName} • ${material.fileSizeKB} KB',
                  style: const TextStyle(color: Colors.grey),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _confirmDeleteMaterial(material),
                ),
                onTap: () {
                  // ✅ Could navigate to a preview page or open file
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Preview ${material.title}")),
                  );
                },
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
