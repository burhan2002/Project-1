import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;

class DownloadService {
  static Future<String?> downloadFile({
    required String url,
    required String fileName,
    bool openAfterDownload = true,
  }) async {
    if (kIsWeb) {
      return null;
    }

    try {
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {}
      }

      Directory? dir;
      if (Platform.isAndroid) {
        dir = await getExternalStorageDirectory();
      } else if (Platform.isIOS) {
        dir = await getApplicationDocumentsDirectory();
      } else {
        dir = await getDownloadsDirectory();
      }

      if (dir == null) {
        dir = await getApplicationDocumentsDirectory();
      }

      final savePath = p.join(dir.path, fileName);
      final file = File(savePath);

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);

        if (openAfterDownload) {
          await OpenFile.open(savePath);
        }

        return savePath;
      } else {
        throw Exception('Failed to download file: ${response.statusCode}');
      }
    } catch (e) {
      print('Download error: $e');
      rethrow;
    }
  }

  static Future<String?> saveBytes({
    required List<int> bytes,
    required String fileName,
    bool openAfterDownload = true,
  }) async {
    if (kIsWeb) return null;

    try {
      Directory? dir;
      if (Platform.isAndroid) {
        dir = await getExternalStorageDirectory();
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      if (dir == null) {
        dir = await getApplicationDocumentsDirectory();
      }

      final savePath = p.join(dir.path, fileName);
      final file = File(savePath);
      await file.writeAsBytes(bytes);

      if (openAfterDownload) {
        await OpenFile.open(savePath);
      }

      return savePath;
    } catch (e) {
      print('Save bytes error: $e');
      rethrow;
    }
  }
}
