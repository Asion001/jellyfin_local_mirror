import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppSettings {
  static const String _fileName = 'settings.json';
  static const String _downloadRootKey = 'download_root';
  static const String _defaultFolderName = 'downloads';
  File? _file;

  Future<File> _getFile() async {
    if (_file != null) {
      return _file!;
    }
    final directory = await getApplicationSupportDirectory();
    _file = File(p.join(directory.path, _fileName));
    return _file!;
  }

  Future<Map<String, dynamic>> _readSettings() async {
    final file = await _getFile();
    if (!file.existsSync()) {
      return <String, dynamic>{};
    }
    final contents = await file.readAsString();
    if (contents.trim().isEmpty) {
      return <String, dynamic>{};
    }
    final decoded = jsonDecode(contents);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    return <String, dynamic>{};
  }

  Future<void> _writeSettings(Map<String, dynamic> settings) async {
    final file = await _getFile();
    await file.writeAsString(jsonEncode(settings));
  }

  Future<String?> getDownloadRoot() async {
    final settings = await _readSettings();
    final value = settings[_downloadRootKey];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  Future<String> getEffectiveDownloadRoot() async {
    final stored = await getDownloadRoot();
    if (stored != null) {
      return stored;
    }
    final directory = await getApplicationDocumentsDirectory();
    return p.join(directory.path, _defaultFolderName);
  }

  Future<void> setDownloadRoot(String? value) async {
    final settings = await _readSettings();
    if (value == null || value.trim().isEmpty) {
      settings.remove(_downloadRootKey);
    } else {
      settings[_downloadRootKey] = value.trim();
    }
    await _writeSettings(settings);
  }
}
