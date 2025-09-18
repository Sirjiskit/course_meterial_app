import 'dart:convert';
import 'dart:io';

import 'package:course_app/models/course_material.dart';
import 'package:course_app/models/course_model.dart';
import 'package:course_app/services/cache_service.dart';
import 'package:course_app/services/course_service.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class StudentCourseDetailScreen extends StatefulWidget {
  final Course course;
  const StudentCourseDetailScreen({super.key, required this.course});

  @override
  State<StudentCourseDetailScreen> createState() =>
      _StudentCourseDetailScreenState();
}

class _StudentCourseDetailScreenState extends State<StudentCourseDetailScreen> {
  final _courseService = CourseService();
  final _cacheService = CacheService();

  final Map<String, double> _progress = {}; // download progress tracker

  @override
  void initState() {
    super.initState();
    _cacheService.init();
  }

  Future<void> _downloadMaterial(CourseMaterial m) async {
    try {
      setState(() => _progress[m.id] = 0.01);

      final bytes = base64Decode(m.fileBase64);
      final dir = await getApplicationDocumentsDirectory();
      final courseDir = Directory(
        '${dir.path}/course_${widget.course.courseId}',
      );
      if (!courseDir.existsSync()) courseDir.createSync(recursive: true);

      final filePath = '${courseDir.path}/${m.fileName}';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      await _cacheService.updateLocalPath(
        m.id, // ✅ use Firestore doc id as cache key
        filePath,
      );

      setState(() {
        m.localPath = filePath;
        _progress.remove(m.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${m.title} saved for offline use')),
      );
    } catch (e) {
      setState(() => _progress.remove(m.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _openFile(CourseMaterial m) async {
    try {
      String? path = m.localPath;

      if (path == null || path.isEmpty) {
        // decode Base64 on the fly to a temp file
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/${m.fileName}');
        await tempFile.writeAsBytes(base64Decode(m.fileBase64));
        path = tempFile.path;
      }

      await OpenFilex.open(path);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open file: $e')));
    }
  }

  Widget _buildMaterialTile(CourseMaterial m) {
    final downloading = _progress.containsKey(m.id);
    final downloaded = m.localPath?.isNotEmpty == true;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(
          downloaded ? Icons.insert_drive_file : Icons.cloud_download,
          color: downloaded ? Colors.green : Colors.blueGrey,
        ),
        title: Text(
          m.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: downloading
            ? LinearProgressIndicator(value: _progress[m.id])
            : Text(downloaded ? 'Available offline' : 'Tap to download'),
        trailing: IconButton(
          icon: Icon(downloaded ? Icons.open_in_new : Icons.download),
          onPressed: downloading
              ? null
              : () => downloaded ? _openFile(m) : _downloadMaterial(m),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      body: StreamBuilder<List<CourseMaterial>>(
        stream: _courseService.getMaterialsWithCache(widget.course.courseId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              snapshot.data == null) {
            final cached = _cacheService.getCachedMaterials(
              widget.course.courseId,
            );
            if (cached.isNotEmpty) return _buildBody(cached);
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildError(snapshot.error.toString());
          }

          final materials =
              snapshot.data ??
              _cacheService.getCachedMaterials(widget.course.courseId);
          if (materials.isEmpty) {
            return _buildEmptyState();
          }

          return _buildBody(materials);
        },
      ),
    );
  }

  Widget _buildBody(List<CourseMaterial> materials) {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.course.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.course.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Course Materials",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...materials.map(_buildMaterialTile),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              "No materials available yet",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            const Text(
              "Your lecturer hasn’t uploaded any materials for this course yet. "
              "Pull to refresh or check back later.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
            const SizedBox(height: 16),
            const Text(
              "Failed to load materials",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }
}
