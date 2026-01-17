import 'dart:convert';
import 'dart:io';

import 'package:jellyfin_local_mirror/features/media/data/models/media_item_model.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

abstract class MediaLocalDataSource {
  Future<List<MediaItem>> getLocalMedia();
  Future<void> saveMedia(MediaItem mediaItem);
  Future<void> deleteMedia(String mediaId);
}

class JsonFileMediaLocalDataSource implements MediaLocalDataSource {
  static const String _fileName = 'local_media.json';
  File? _file;

  Future<File> _getFile() async {
    if (_file != null) {
      return _file!;
    }
    final directory = await getApplicationSupportDirectory();
    _file = File(path.join(directory.path, _fileName));
    return _file!;
  }

  Future<List<MediaItemModel>> _readModels() async {
    final file = await _getFile();
    if (!file.existsSync()) {
      return const [];
    }
    final contents = await file.readAsString();
    if (contents.trim().isEmpty) {
      return const [];
    }
    final raw = jsonDecode(contents);
    if (raw is! List) {
      return const [];
    }
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (entry) => MediaItemModel.fromJson(
            entry.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList(growable: false);
  }

  Future<void> _writeModels(List<MediaItemModel> models) async {
    final file = await _getFile();
    final payload = jsonEncode(
      models.map((model) => model.toJson()).toList(growable: false),
    );
    await file.writeAsString(payload, flush: true);
  }

  @override
  Future<List<MediaItem>> getLocalMedia() async {
    try {
      final models = await _readModels();
      return models.map((model) => model.toEntity()).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveMedia(MediaItem mediaItem) async {
    final updated = mediaItem.copyWith(isSynced: true);
    final models = await _readModels();
    final index = models.indexWhere((item) => item.id == updated.id);
    final model = MediaItemModel.fromEntity(updated);
    if (index == -1) {
      models.add(model);
    } else {
      models[index] = model;
    }
    await _writeModels(models);
  }

  @override
  Future<void> deleteMedia(String mediaId) async {
    final models = await _readModels();
    final updated = models.where((item) => item.id != mediaId).toList();
    await _writeModels(updated);
  }
}
