class SyncStorageManager {
  static const String downloadRoot = '/downloads';
  static const String _fallbackName = 'media';
  static const int _maxSegmentLength = 64;
  static const Set<String> _reservedNames = {
    'con',
    'prn',
    'aux',
    'nul',
    'com1',
    'com2',
    'com3',
    'com4',
    'com5',
    'com6',
    'com7',
    'com8',
    'com9',
    'lpt1',
    'lpt2',
    'lpt3',
    'lpt4',
    'lpt5',
    'lpt6',
    'lpt7',
    'lpt8',
    'lpt9',
  };
  final Map<String, String> _storedMedia = {};

  String registerMedia(String mediaId, {String? fileName}) {
    final existing = _storedMedia[mediaId];
    if (existing != null) {
      return existing;
    }
    final candidate =
        (fileName == null || fileName.trim().isEmpty) ? mediaId : fileName;
    final mediaSegment = _sanitizeSegment(mediaId);
    final nameSegment = _sanitizeSegment(candidate);
    final safeName = _combineSegments(mediaSegment, nameSegment);
    final path = _buildPath(downloadRoot, safeName);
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
    var cleaned = value
        .replaceAll(RegExp(r'[\\\\/]'), '_')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '_')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'\.{2,}'), '_')
        .replaceAll(RegExp(r'^[._]+'), '')
        .replaceAll(RegExp(r'[._]+$'), '')
        .trim();
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      cleaned = _fallbackName;
    }
    if (_reservedNames.contains(cleaned.toLowerCase())) {
      cleaned = '${cleaned}_file';
    }
    return cleaned;
  }

  String _truncateName(String value, [int maxLength = _maxSegmentLength]) {
    if (value.runes.length <= maxLength) {
      return value;
    }
    return String.fromCharCodes(value.runes.take(maxLength));
  }

  String _combineSegments(String mediaSegment, String nameSegment) {
    if (mediaSegment.isEmpty) {
      return _truncateName(nameSegment);
    }
    if (nameSegment.isEmpty) {
      return _truncateName(mediaSegment);
    }
    const separator = '-';
    final mediaLength = mediaSegment.runes.length;
    final maxNameLength = _maxSegmentLength - mediaLength - separator.length;
    final trimmedName =
        maxNameLength > 0 ? _truncateName(nameSegment, maxNameLength) : '';
    final combined = trimmedName.isEmpty
        ? _truncateName(mediaSegment)
        : '$mediaSegment$separator$trimmedName';
    return _truncateName(combined);
  }

  String _buildPath(String root, String fileName) {
    if (root.endsWith('/')) {
      return '$root$fileName';
    }
    return '$root/$fileName';
  }
}
