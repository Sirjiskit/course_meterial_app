# Flutter Course Learning App — Step‑by‑Step Plan & Starter Code

> Android app (Flutter) using Firebase (Auth, Firestore, Storage) + local caching (Hive / local files). Two roles: **lecturer** and **student**.

---

## Quick overview (what we'll build)

- **Lecturers**: sign up, create courses, upload course materials (PDF/video/docs), view and approve student registration requests for their courses.
- **Students**: sign up, browse lecturer-created courses, request/register for a course, view course materials once approved.
- Offline friendly: cache course list & metadata with Hive, download materials for offline access.
- Secure: Firebase Auth + Firestore security rules + Storage rules to enforce role-based access.

---

## Tech stack & packages

- Flutter (null-safety, latest stable)
- Firebase:
  - `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`
- State management: `provider` (simple) — you can switch to Riverpod/Bloc later.
- Caching / local persistence: `hive`, `hive_flutter` for metadata; `path_provider` + `dio` for file downloads.
- Helpful UI / utilities: `cached_network_image`, `file_picker` (for lecturer uploads), `mime` or `path`.

**Suggested `pubspec.yaml` deps** (use latest compatible versions):

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^2.x.x
  firebase_auth: ^4.x.x
  cloud_firestore: ^4.x.x
  firebase_storage: ^11.x.x
  provider: ^6.x.x
  hive: ^2.x.x
  hive_flutter: ^1.x.x
  cached_network_image: ^3.x.x
  file_picker: ^5.x.x
  path_provider: ^2.x.x
  dio: ^5.x.x
  path: ^1.x.x
  mime: ^1.x.x
```

---

## Firebase setup (high level)

1. Create Firebase project in console.
2. Add Android app (get `google-services.json`) and put it under `android/app/`.
3. Enable **Email/Password** sign-in method in Authentication.
4. Create Firestore (start in test mode while developing) and enable Storage.
5. Add Android SHA-1 (for Google sign-in later if needed).

---

## Firestore data model (recommended)

Collections & documents:

```
users/{uid} = {
  displayName: string,
  email: string,
  role: 'student' | 'lecturer',
  createdAt: Timestamp,
}

courses/{courseId} = {
  title: string,
  description: string,
  lecturerId: uid,
  createdAt: Timestamp,
}

courses/{courseId}/materials/{materialId} = {
  title: string,
  fileUrl: string,
  fileName: string,
  mimeType: string,
  uploadedAt: Timestamp,
}

courses/{courseId}/registrations/{studentUid} = {
  studentId: uid,         // doc id is studentUid optionally
  status: 'pending' | 'approved' | 'rejected',
  requestedAt: Timestamp,
  approvedAt: Timestamp?,
  approvedBy: uid?,
}
```

Notes:
- Using `registrations` as a subcollection under `courses` makes it easy for the lecturer to see requests for that course.
- Alternatively keep a top-level `registrations` collection if you want to query by student across many courses.

---

## Firestore security rules (concept)

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // helper: get user role
    function userRole(uid) {
      return get(/databases/$(database)/documents/users/$(uid)).data.role;
    }

    match /users/{userId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.auth.uid == userId;
      allow update: if request.auth != null && request.auth.uid == userId;
    }

    match /courses/{courseId} {
      allow read: if true; // courses visible to all
      allow create: if request.auth != null && userRole(request.auth.uid) == 'lecturer';
      allow update, delete: if request.auth != null && resource.data.lecturerId == request.auth.uid;

      match /materials/{materialId} {
        allow read: if request.auth != null && (
          // lecturer who owns course
          get(/databases/$(database)/documents/courses/$(courseId)).data.lecturerId == request.auth.uid
          // OR student with approved registration
          || (exists(/databases/$(database)/documents/courses/$(courseId)/registrations/$(request.auth.uid))
              && get(/databases/$(database)/documents/courses/$(courseId)/registrations/$(request.auth.uid)).data.status == 'approved')
        );
        allow create: if request.auth != null && get(/databases/$(database)/documents/courses/$(courseId)).data.lecturerId == request.auth.uid;
        allow delete: if request.auth != null && get(/databases/$(database)/documents/courses/$(courseId)).data.lecturerId == request.auth.uid;
      }

      match /registrations/{studentId} {
        // Students can request registration (create) but cannot set status to 'approved'
        allow create: if request.auth != null && request.auth.uid == studentId;
        // Lecturer who owns course can update status
        allow update: if request.auth != null && get(/databases/$(database)/documents/courses/$(courseId)).data.lecturerId == request.auth.uid;
        allow read: if request.auth != null && (get(/databases/$(database)/documents/courses/$(courseId)).data.lecturerId == request.auth.uid || request.auth.uid == studentId);
      }
    }
  }
}
```

**Storage rules (concept):** allow upload under `courses/{courseId}/materials/*` only if user is lecturer of that course.

---

## App architecture & folder structure

```
lib/
  main.dart
  models/
    user_model.dart
    course_model.dart
    material_model.dart
    registration_model.dart
  services/
    auth_service.dart
    firestore_service.dart
    storage_service.dart
    cache_service.dart
  providers/ (or controllers/)
    auth_provider.dart
    course_provider.dart
  screens/
    auth/login.dart
    auth/signup.dart
    lecturer/dashboard.dart
    lecturer/create_course.dart
    lecturer/course_detail.dart
    lecturer/approve_requests.dart
    student/dashboard.dart
    student/course_detail.dart
    student/material_viewer.dart
  widgets/
    course_card.dart
    material_tile.dart

```

---

## Starter code snippets (key flows)

> These are compact, copy‑able snippets. Put them into your `services/` and `screens/` as needed.

### 1) Initialize Firebase (main.dart)

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// import 'firebase_options.dart' if you used FlutterFire CLI

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Course App',
      home: Scaffold(body: Center(child: Text('Hello'))),
    );
  }
}
```

### 2) AuthService (signup / signin / currentUser)

```dart
// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<User?> signUp({
    required String email,
    required String password,
    required String displayName,
    required String role, // 'student' or 'lecturer'
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final uid = cred.user!.uid;

    await _db.collection('users').doc(uid).set({
      'displayName': displayName,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await cred.user!.updateDisplayName(displayName);
    return cred.user;
  }

  Future<User?> signIn({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return cred.user;
  }

  Future<void> signOut() => _auth.signOut();
}
```

### 3) Create course (lecturer)

```dart
// lib/services/course_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CourseService {
  final _db = FirebaseFirestore.instance;

  Future<String> createCourse({required String title, String? description}) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await _db.collection('courses').add({
      'title': title,
      'description': description ?? '',
      'lecturerId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }
}
```

### 4) Upload material to Storage + add metadata to Firestore

```dart
// lib/services/storage_service.dart
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart' as fb_storage;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as p;
import 'package:mime/mime.dart';

class StorageService {
  final fb_storage.FirebaseStorage _storage = fb_storage.FirebaseStorage.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> uploadMaterial({
    required String courseId,
    required File file,
    required String title,
  }) async {
    final fileName = p.basename(file.path);
    final ref = _storage.ref().child('courses/$courseId/materials/$fileName');
    final uploadTask = ref.putFile(file);
    final snapshot = await uploadTask.whenComplete(() {});
    final downloadUrl = await snapshot.ref.getDownloadURL();

    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

    await _db.collection('courses').doc(courseId).collection('materials').add({
      'title': title,
      'fileUrl': downloadUrl,
      'fileName': fileName,
      'mimeType': mimeType,
      'uploadedAt': FieldValue.serverTimestamp(),
    });
  }
}
```

> Note: use `file_picker` to let lecturers choose a file in the UI.

### 5) Student: request registration for a course

```dart
Future<void> registerForCourse(String courseId) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final regRef = FirebaseFirestore.instance
      .collection('courses')
      .doc(courseId)
      .collection('registrations')
      .doc(uid);

  await regRef.set({
    'studentId': uid,
    'status': 'pending',
    'requestedAt': FieldValue.serverTimestamp(),
  });
}
```

### 6) Lecturer: approve a student

```dart
Future<void> approveStudent(String courseId, String studentUid) async {
  final regRef = FirebaseFirestore.instance
    .collection('courses')
    .doc(courseId)
    .collection('registrations')
    .doc(studentUid);

  await regRef.update({
    'status': 'approved',
    'approvedAt': FieldValue.serverTimestamp(),
    'approvedBy': FirebaseAuth.instance.currentUser!.uid,
  });
}
```

### 7) Student: read materials only when approved

Use a small UI flow: first check registration doc, then show materials stream.

```dart
// Pseudocode for UI
final regDoc = await FirebaseFirestore.instance
  .collection('courses').doc(courseId)
  .collection('registrations').doc(currentUid).get();

if (!regDoc.exists || regDoc.data()['status'] != 'approved') {
  // show message: waiting for approval
} else {
  // show StreamBuilder on materials collection
  StreamBuilder(
    stream: FirebaseFirestore.instance
      .collection('courses').doc(courseId).collection('materials').orderBy('uploadedAt')
      .snapshots(),
    builder: (context, snapshot) => ...
  );
}
```

---

## Caching & offline strategies

1. **Firestore offline persistence**: For mobile, Firestore SDK caches data automatically. You can rely on it for basic offline reads of previously synced documents.
2. **Hive**: use Hive to cache lists & metadata (e.g., course list, materials metadata) for faster launch and to render UI while waiting for network.
3. **File caching**: download important materials to app documents directory using `dio` and store local path in Hive. Use that local file when available.

**Example - download a file and save locally**:

```dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

Future<File> downloadToLocal(String url, String filename) async {
  final dir = await getApplicationDocumentsDirectory();
  final savePath = '${dir.path}/$filename';
  final response = await Dio().get(url, options: Options(responseType: ResponseType.bytes));
  final file = File(savePath);
  await file.writeAsBytes(response.data);
  return file;
}
```

Then store `{'fileUrl': url, 'localPath': savePath}` in a Hive box.

---

## UI UX suggestions (quick)

- Clear role selection on signup (radio buttons).
- Lecturer dashboard: list of courses they own, with quick actions (create, view students, upload material).
- Student dashboard: list of available courses and your registered courses (with status badges: pending / approved).
- Material viewer: support PDF viewer and video player (use packages for each). Also show Download button to save file for offline.

---

## Testing and QA

- Test rules using the Firebase Emulator Suite locally.
- Test storage access: upload a material as a lecturer and attempt access as another user.
- Test offline behavior: open registered course while offline after first sync.

---

## Next steps: simple roadmap (milestones)

1. **Scaffold** Flutter app and Firebase initialization (I can provide exact CLI commands and starter `main.dart`).
2. Implement Authentication (signup/login) + user role creation in Firestore.
3. Lecturer flows: create course + upload materials.
4. Student flows: browse courses + request registration.
5. Lecturer approves students. Student can see materials when approved.
6. Add caching + offline downloads.
7. Add Firestore & Storage rules, integrate Emulator for testing.
8. Polish UI and publish.

---

## What I included in this document

- Firestore data model
- Security rules (concept)
- Folder architecture
- Key service code (auth, course create, file upload, registration, approval)
- Caching strategy + download example
- Roadmap

---

If you want, I can **scaffold the full starter repository** (generate `main.dart`, services files, and a few screens) next — or I can start by giving the exact commands to set up Firebase & Flutter (including `flutterfire` CLI usage).

Which one would you like me to do next? (I can also just generate the complete starter project files right now.)

