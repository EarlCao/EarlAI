import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'constants.dart';

class FileUtils {
  static Future<String> modelFilePath() async {
    final docs = await getApplicationDocumentsDirectory();
    final modelDir = Directory('${docs.path}/models');
    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }
    return '${modelDir.path}/${AppConstants.modelFileName}';
  }

  static Future<bool> isModelReady() async {
    final path = await modelFilePath();
    final file = File(path);
    if (!await file.exists()) return false;
    return (await file.length()) > 1024 * 1024;
  }
}
