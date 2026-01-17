import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';

class MediaItemModel {
  const MediaItemModel({
    required this.id,
    required this.name,
    required this.type,
    this.overview,
    this.parentId,
    this.year,
    this.premiereDate,
    this.communityRating,
    this.officialRating,
    this.runTimeTicks,
    this.genres = const [],
    this.imageTag,
    this.backdropImageTag,
    this.isSynced,
    this.localPath,
    this.seasonNumber,
    this.episodeNumber,
    this.seriesId,
    this.seriesName,
    this.seasonCount,
    this.episodeCount,
  });

  final String id;
  final String name;
  final String type;
  final String? overview;
  final String? parentId;
  final int? year;
  final String? premiereDate;
  final double? communityRating;
  final String? officialRating;
  final int? runTimeTicks;
  final List<String> genres;
  final String? imageTag;
  final String? backdropImageTag;
  final bool? isSynced;
  final String? localPath;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? seriesId;
  final String? seriesName;
  final int? seasonCount;
  final int? episodeCount;

  factory MediaItemModel.fromEntity(MediaItem item) {
    return MediaItemModel(
      id: item.id,
      name: item.name,
      type: item.type.name,
      overview: item.overview,
      parentId: item.parentId,
      year: item.year,
      premiereDate: item.premiereDate,
      communityRating: item.communityRating,
      officialRating: item.officialRating,
      runTimeTicks: item.runTimeTicks,
      genres: item.genres,
      imageTag: item.imageTag,
      backdropImageTag: item.backdropImageTag,
      isSynced: item.isSynced,
      localPath: item.localPath,
      seasonNumber: item.seasonNumber,
      episodeNumber: item.episodeNumber,
      seriesId: item.seriesId,
      seriesName: item.seriesName,
      seasonCount: item.seasonCount,
      episodeCount: item.episodeCount,
    );
  }

  factory MediaItemModel.fromJson(Map<String, dynamic> json) {
    final genresRaw = json['genres'];
    final ratingRaw = json['communityRating'];
    return MediaItemModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? MediaType.folder.name).toString(),
      overview: json['overview'] as String?,
      parentId: json['parentId'] as String?,
      year: json['year'] is int ? json['year'] as int : null,
      premiereDate: json['premiereDate'] as String?,
      communityRating: ratingRaw is num ? ratingRaw.toDouble() : null,
      officialRating: json['officialRating'] as String?,
      runTimeTicks: json['runTimeTicks'] is int
          ? json['runTimeTicks'] as int
          : null,
      genres: genresRaw is List
          ? genresRaw.map((genre) => genre.toString()).toList()
          : const [],
      imageTag: json['imageTag'] as String?,
      backdropImageTag: json['backdropImageTag'] as String?,
      isSynced: json['isSynced'] as bool?,
      localPath: json['localPath'] as String?,
      seasonNumber: json['seasonNumber'] is int
          ? json['seasonNumber'] as int
          : null,
      episodeNumber: json['episodeNumber'] is int
          ? json['episodeNumber'] as int
          : null,
      seriesId: json['seriesId'] as String?,
      seriesName: json['seriesName'] as String?,
      seasonCount: json['seasonCount'] is int
          ? json['seasonCount'] as int
          : null,
      episodeCount: json['episodeCount'] is int
          ? json['episodeCount'] as int
          : null,
    );
  }

  MediaItem toEntity() {
    return MediaItem(
      id: id,
      name: name,
      type: _parseMediaType(type),
      overview: overview,
      parentId: parentId,
      year: year,
      premiereDate: premiereDate,
      communityRating: communityRating,
      officialRating: officialRating,
      runTimeTicks: runTimeTicks,
      genres: genres,
      imageTag: imageTag,
      backdropImageTag: backdropImageTag,
      isSynced: isSynced,
      localPath: localPath,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      seriesId: seriesId,
      seriesName: seriesName,
      seasonCount: seasonCount,
      episodeCount: episodeCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'overview': overview,
      'parentId': parentId,
      'year': year,
      'premiereDate': premiereDate,
      'communityRating': communityRating,
      'officialRating': officialRating,
      'runTimeTicks': runTimeTicks,
      'genres': genres,
      'imageTag': imageTag,
      'backdropImageTag': backdropImageTag,
      'isSynced': isSynced,
      'localPath': localPath,
      'seasonNumber': seasonNumber,
      'episodeNumber': episodeNumber,
      'seriesId': seriesId,
      'seriesName': seriesName,
      'seasonCount': seasonCount,
      'episodeCount': episodeCount,
    };
  }

  static MediaType _parseMediaType(String value) {
    for (final type in MediaType.values) {
      if (type.name == value) {
        return type;
      }
    }
    return MediaType.folder;
  }
}
