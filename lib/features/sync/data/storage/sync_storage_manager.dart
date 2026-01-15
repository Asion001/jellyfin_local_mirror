class SyncStorageManager {
  static const String downloadRoot = '/downloads';
  final Map<String, String> _storedMedia = {};

  String registerMedia(String mediaId, {String? fileName}) {
    final existing = _storedMedia[mediaId];
    if (existing != null) {
      return existing;
    }
    final candidate =
        (fileName == null || fileName.trim().isEmpty) ? mediaId : fileName;
    final safeName = _sanitizeSegment(candidate);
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

  String _sanitizeSegment(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[\\\\/]'), '_')
        .replaceAll('..', '_')
        .replaceAll(RegExp(r'^[._]+'), '')
        .trim();
    return cleaned.isEmpty ? 'media' : cleaned;
  }
}
