import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:course_app/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> _enrolledStream(String uid) {
    return FirebaseFirestore.instance
        .collection('course_registrations')
        .where('studentId', isEqualTo: uid)
        .where('status', isEqualTo: 'approved')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _pendingStream(String uid) {
    return FirebaseFirestore.instance
        .collection('course_registrations')
        .where('studentId', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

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
          return _statCard(context, title, '—', icon, color, error: true);
        }
        if (!snapshot.hasData) {
          return _statCard(context, title, '...', icon, color);
        }
        final count = snapshot.data!.docs.length.toString();
        return _statCard(context, title, count, icon, color);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Dashboard')),
        body: const Center(
          child: Text('Please sign in to see your dashboard.'),
        ),
      );
    }
    final uid = user.uid;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        title: const Text("Student Dashboard"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting Section
            Text(
              "Hello 👋",
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              "Welcome back! Here’s your current status.",
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),

            // Stats Cards Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statCardStream(
                  "Enrolled",
                  _enrolledStream(uid),
                  Icons.book,
                  Colors.green,
                ),
                _statCardStream(
                  "Pending",
                  _pendingStream(uid),
                  Icons.hourglass_top,
                  Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Actions Section
            Text(
              "Quick Actions",
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            _actionButton(
              context,
              icon: Icons.book,
              text: "Go to My Courses",
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.studentCourses),
            ),
            const SizedBox(height: 12),

            _actionButton(
              context,
              icon: Icons.history,
              text: "View Registrations",
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.studentRegistrations),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
    BuildContext context, // 👈 Pass context here
    String title,
    String value,
    IconData icon,
    Color color, {
    bool error = false,
  }) {
    return Container(
      width: 150,
      child: Card(
        elevation: 4,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                radius: 26,
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: error ? Colors.red : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: error ? Colors.red : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          elevation: 2,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(icon, size: 22),
        label: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        onPressed: onTap,
      ),
    );
  }
}
