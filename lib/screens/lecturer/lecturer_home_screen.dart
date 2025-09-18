import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LecturerHomeScreen extends StatelessWidget {
  const LecturerHomeScreen({super.key});

  // 🔹 Firestore Streams
  Stream<QuerySnapshot<Map<String, dynamic>>> _coursesStream(String uid) {
    return FirebaseFirestore.instance
        .collection('courses')
        .where('lecturerId', isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _registrationsStream(
    String uid,
    String status,
  ) {
    return FirebaseFirestore.instance
        .collection('course_registrations')
        .where('lecturerId', isEqualTo: uid)
        .where('status', isEqualTo: status)
        .snapshots();
  }

  // 🔹 Reusable stat card with stream
  Widget _statCardStream(
    String title,
    Stream<QuerySnapshot<Map<String, dynamic>>> stream,
    IconData icon,
    Color color,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("Firestore error in $title: ${snapshot.error}");
          return _statCard(title, '—', icon, color, error: true);
        }

        if (!snapshot.hasData) {
          return _statCard(title, '...', icon, color);
        }

        final count = snapshot.data!.docs.length;
        debugPrint("[$title] Found $count documents");

        return _statCard(title, count.toString(), icon, color);
      },
    );
  }

  // 🔹 Single stat card UI
  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color, {
    bool error = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withOpacity(0.15),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: error ? Colors.red : Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lecturer Dashboard')),
        body: const Center(
          child: Text('Please sign in to see your dashboard.'),
        ),
      );
    }

    final uid = user.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Lecturer Dashboard"),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome back 👋",
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            // 🔹 Stats Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _statCardStream(
                  "Courses",
                  _coursesStream(uid),
                  Icons.book,
                  Theme.of(context).colorScheme.primary,
                ),
                _statCardStream(
                  "Approved",
                  _registrationsStream(uid, 'approved'),
                  Icons.check_circle,
                  Colors.green,
                ),
                _statCardStream(
                  "Pending",
                  _registrationsStream(uid, 'pending'),
                  Icons.hourglass_top,
                  Colors.orange,
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Icon(Icons.more_horiz, color: Colors.grey),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 🔹 Quick Actions Section
            Text(
              "Quick Actions",
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            _actionButton(
              context,
              icon: Icons.add,
              label: "Create New Course",
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.lecturerCreateCourse),
            ),
            const SizedBox(height: 10),
            _actionButton(
              context,
              icon: Icons.group,
              label: "View Registrations",
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.lecturerRegistrations),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 3,
      ),
      onPressed: onTap,
    );
  }
}
