import 'package:path/path.dart' as p;

class SyncStorageManager {
  static const String defaultDownloadRoot = '/downloads';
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

  String registerMedia(
    String mediaId, {
    String? fileName,
    String? downloadRoot,
    String? mediaTitle,
    String? mediaType,
    String? seriesName,
    int? seasonNumber,
  }) {
    final existing = _storedMedia[mediaId];
    if (existing != null) {
      return existing;
    }
    final root = (downloadRoot == null || downloadRoot.trim().isEmpty)
        ? defaultDownloadRoot
        : downloadRoot.trim();
    final candidate = (fileName == null || fileName.trim().isEmpty)
        ? mediaId
        : fileName;
    final safeTitle = _sanitizeSegment(mediaTitle ?? candidate);
    final libraryFolder = _libraryFolder(mediaType);
    final seriesFolder = _sanitizeSegment(seriesName ?? safeTitle);
    final seasonFolder = _formatSeasonFolder(seasonNumber);
    final extension = _sanitizeExtension(p.extension(candidate));
    final fileBase = safeTitle.isEmpty ? _sanitizeSegment(mediaId) : safeTitle;
    final fileNameSegment = _appendExtension(fileBase, extension);
    final segments = <String>[
      root,
      libraryFolder,
      if (libraryFolder == 'movies') safeTitle,
      if (libraryFolder == 'shows') seriesFolder,
      if (seasonFolder != null) seasonFolder,
      fileNameSegment,
    ];
    final path = _buildPath(segments);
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
        .replaceAll(RegExp(r'[\\/]'), '_')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '_')
        .replaceAll(RegExp(r'[^A-Za-z0-9._\- ]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\.{2,}'), '_')
        .replaceAll(RegExp(r'^[._ ]+'), '')
        .replaceAll(RegExp(r'[._ ]+$'), '')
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

  String _libraryFolder(String? mediaType) {
    final normalized = mediaType?.toLowerCase().trim();
    if (normalized == 'movie' || normalized == 'movies') {
      return 'movies';
    }
    if (normalized == 'series' ||
        normalized == 'season' ||
        normalized == 'episode' ||
        normalized == 'show' ||
        normalized == 'shows' ||
        normalized == 'tv') {
      return 'shows';
    }
    return 'media';
  }

  String? _formatSeasonFolder(int? seasonNumber) {
    if (seasonNumber == null || seasonNumber <= 0) {
      return null;
    }
    return 'Season $seasonNumber';
  }

  String _sanitizeExtension(String extension) {
    if (extension.trim().isEmpty) {
      return '';
    }
    if (!extension.startsWith('.')) {
      return '.${extension.trim()}';
    }
    return extension.trim();
  }

  String _appendExtension(String base, String extension) {
    final trimmedBase = _truncateName(_sanitizeSegment(base));
    if (extension.isEmpty) {
      return trimmedBase;
    }
    final maxBaseLength = (_maxSegmentLength - extension.length)
        .clamp(1, _maxSegmentLength)
        .toInt();
    return '${_truncateName(trimmedBase, maxBaseLength)}$extension';
  }

  String _buildPath(List<String> segments) {
    final cleaned = segments
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    if (cleaned.isEmpty) {
      return defaultDownloadRoot;
    }
    return p.joinAll(cleaned);
  }
}
