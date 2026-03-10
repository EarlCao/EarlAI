import 'dart:io';

import 'package:path_provider/path_provider.dart';

class FileUtils {
  static Future<String> modelDirPath() async {
    final docs = await getApplicationDocumentsDirectory();
    final modelDir = Directory('${docs.path}/models');
    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }
    return modelDir.path;
  }

  static Future<bool> fileLooksValid(String path) async {
    final file = File(path);
    if (!await file.exists()) return false;
    return (await file.length()) > 1024 * 1024;
  }
}
