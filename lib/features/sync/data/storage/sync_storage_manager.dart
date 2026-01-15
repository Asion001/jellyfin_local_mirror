class SyncStorageManager {
  static const String downloadRoot = '/downloads';
  final Map<String, String> _storedMedia = {};

  String registerMedia(String mediaId, {String? fileName}) {
    final safeName = (fileName == null || fileName.isEmpty) ? mediaId : fileName;
    final path = '$downloadRoot/$safeName';
    _storedMedia[mediaId] = path;
    return path;
  }

  String? getMediaPath(String mediaId) {
    return _storedMedia[mediaId];
  }

  bool removeMedia(String mediaId) {
    return _storedMedia.remove(mediaId) != null;
  }

  List<String> listMediaIds() {
    return _storedMedia.keys.toList(growable: false);
  }
}
