import 'package:course_app/models/course_material.dart';
import 'package:hive/hive.dart';

class CacheService {
  static const String boxName = 'course_materials';
  static bool _initialized = false;

  /// Initialize Hive box safely
  Future<void> init() async {
    if (!_initialized) {
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(CourseMaterialAdapter());
      }
      await Hive.openBox<CourseMaterial>(boxName);
      _initialized = true;
    }
  }

  /// Save multiple materials into cache
  Future<void> saveMaterials(List<CourseMaterial> materials) async {
    await init(); // ✅ Ensure box is open
    final box = Hive.box<CourseMaterial>(boxName);

    for (final material in materials) {
      final key = material.id;
      if (box.containsKey(key)) {
        final existing = box.get(key)!;
        // Preserve localPath if already downloaded
        material.localPath = existing.localPath ?? material.localPath;
      }
      await box.put(key, material);
    }
  }

  /// Get cached materials for a specific course
  List<CourseMaterial> getCachedMaterials(String courseId) {
    if (!Hive.isBoxOpen(boxName)) {
      return []; // ✅ Prevent HiveError if called too early
    }
    final box = Hive.box<CourseMaterial>(boxName);
    return box.values.where((m) => m.courseId == courseId).toList();
  }

  /// Update a single material's localPath (after download)
  Future<void> updateLocalPath(String id, String localPath) async {
    await init(); // ✅ Ensure box is open
    final box = Hive.box<CourseMaterial>(boxName);
    if (box.containsKey(id)) {
      final m = box.get(id)!;
      m.localPath = localPath;
      await box.put(id, m);
    }
  }
}
