import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class DownloadService {
  final Dio _dio = Dio();

  /// Downloads [url] and saves it to app documents directory under [subdir] (optional).
  /// Returns the saved file path.
  /// [onProgress] receives (receivedBytes, totalBytes).
  Future<String> downloadFile({
    required String url,
    required String fileName,
    String? subdir,
    void Function(int received, int total)? onProgress,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final targetDir = subdir == null ? dir.path : p.join(dir.path, subdir);
    final targetDirectory = Directory(targetDir);
    if (!await targetDirectory.exists()) {
      await targetDirectory.create(recursive: true);
    }

    final savePath = p.join(targetDir, fileName);
    // If file already exists, return path
    final existing = File(savePath);
    if (await existing.exists()) return savePath;

    try {
      await _dio.download(
        url,
        savePath,
        onReceiveProgress: (received, total) {
          if (onProgress != null) onProgress(received, total);
        },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          receiveTimeout: Duration(minutes: 0),
        ),
      );

      return savePath;
    } catch (e) {
      // cleanup partially downloaded file
      final f = File(savePath);
      if (await f.exists()) await f.delete();
      rethrow;
    }
  }
}
