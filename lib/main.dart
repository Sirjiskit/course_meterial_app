import 'package:course_app/app_theme.dart';
import 'package:course_app/firebase_options.dart';
import 'package:course_app/routes.dart';
import 'package:course_app/screens/auth/login.dart';
import 'package:course_app/screens/auth/signup.dart';
import 'package:course_app/screens/lecturer/approve_requests.dart';
import 'package:course_app/screens/lecturer/course_list.dart';
import 'package:course_app/screens/lecturer/create_course.dart';
import 'package:course_app/screens/lecturer/dashboard.dart';
import 'package:course_app/screens/lecturer/lecturer_home_screen.dart';
import 'package:course_app/screens/student/dashboard.dart';
import 'package:course_app/screens/student/sourse_registration_screen.dart';
import 'package:course_app/screens/student/student_courses_screen.dart';
import 'package:course_app/screens/student/student_home_screen.dart';
import 'package:course_app/services/auth_service.dart';
import 'package:course_app/services/cache_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lottie/lottie.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await Hive.initFlutter();
  final cache = CacheService();
  await cache.init();
  runApp(const MyApp());
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Handling background message: ${message.messageId}');
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyApp();
}

class _MyApp extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    initDCM();
  }

  void initDCM() async {
    final fcm = FirebaseMessaging.instance;
    NotificationSettings settings = await fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('User granted permission: ${settings.authorizationStatus}');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Course App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/', // entry route
      routes: {
        '/': (context) => const SplashScreen(),
        '/dashboard': (context) => DashboardRouter(),
        '/signup': (context) => SignupScreen(),
        '/login': (context) => LoginScreen(),

        // Lecturer Routes
        '/lecturer/create_course': (context) => const CreateCourseScreen(),
        '/lecturer/registrations': (context) =>
            const PendingRegistrationsScreen(),
        '/lecturer/courses': (context) => const CourseListScreen(),
        '/lecturer/home': (context) => const LecturerHomeScreen(),

        // Student Routes
        '/student/registrations': (context) =>
            StudentCourseRegistrationScreen(),
        '/student/courses': (context) => StudentCoursesScreen(),
        '/student/home': (context) => const StudentHomeScreen(),
      },
    );
  }
}

/// Optional splash/loading screen before auth check
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(Duration(seconds: 3), () {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.dashboard,
          (route) => false,
        );
      });
    });
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: 50),
            // From assets
            Lottie.asset(
              'assets/lottie/splash.json',
              width: MediaQuery.of(context).size.width - 40,
              height: MediaQuery.of(context).size.width - 40,
              repeat: true,
              reverse: false,
              animate: true,
            ),
            SizedBox(height: 30),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                "Computer Based Student Information Management System",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                "(A Case Study of School of Science the Polytechnic Bali)",
                style: TextStyle(fontWeight: FontWeight.w400, fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
            Spacer(),
            SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}

/// Decides which dashboard to show based on Firestore role
/// Decides where to navigate after splash screen
class DashboardRouter extends StatelessWidget {
  final _auth = FirebaseAuth.instance;
  final _authService = AuthService();

  DashboardRouter({super.key});

  @override
  Widget build(BuildContext context) {
    // Listen to auth state changes (works across restarts)
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: 50),
                // From assets
                Lottie.asset(
                  'assets/lottie/splash.json',
                  width: MediaQuery.of(context).size.width - 40,
                  height: MediaQuery.of(context).size.width - 40,
                  repeat: true,
                  reverse: false,
                  animate: true,
                ),
                SizedBox(height: 30),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Computer Based Student Information Management System",
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "(A Case Study of School of Science the Polytechnic Bali)",
                    style: TextStyle(fontWeight: FontWeight.w400, fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                ),
                Spacer(),
                Center(child: CircularProgressIndicator()),
                SizedBox(height: 50),
              ],
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // Logged in -> Fetch role before deciding dashboard
        return FutureBuilder<String?>(
          future: _authService.getUserRole(),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (roleSnap.hasError) {
              return Scaffold(
                body: Center(child: Text("Error: ${roleSnap.error}")),
              );
            }

            final role = roleSnap.data;
            if (role == 'lecturer') {
              return const LecturerDashboard();
            } else {
              return const StudentDashboard();
            }
          },
        );
      },
    );
  }
}
