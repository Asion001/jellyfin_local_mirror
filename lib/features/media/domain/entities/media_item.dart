import 'package:equatable/equatable.dart';

/// Types of media items
enum MediaType {
  movie,
  series,
  season,
  episode,
  folder,
}

/// Represents a media item from Jellyfin
class MediaItem extends Equatable {
  final String id;
  final String name;
  final MediaType type;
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
  
  // Episode specific
  final int? seasonNumber;
  final int? episodeNumber;
  final String? seriesId;
  final String? seriesName;
  
  // Series specific
  final int? seasonCount;
  final int? episodeCount;

  const MediaItem({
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

  MediaItem copyWith({
    String? id,
    String? name,
    MediaType? type,
    String? overview,
    String? parentId,
    int? year,
    String? premiereDate,
    double? communityRating,
    String? officialRating,
    int? runTimeTicks,
    List<String>? genres,
    String? imageTag,
    String? backdropImageTag,
    bool? isSynced,
    String? localPath,
    int? seasonNumber,
    int? episodeNumber,
    String? seriesId,
    String? seriesName,
    int? seasonCount,
    int? episodeCount,
  }) {
    return MediaItem(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      overview: overview ?? this.overview,
      parentId: parentId ?? this.parentId,
      year: year ?? this.year,
      premiereDate: premiereDate ?? this.premiereDate,
      communityRating: communityRating ?? this.communityRating,
      officialRating: officialRating ?? this.officialRating,
      runTimeTicks: runTimeTicks ?? this.runTimeTicks,
      genres: genres ?? this.genres,
      imageTag: imageTag ?? this.imageTag,
      backdropImageTag: backdropImageTag ?? this.backdropImageTag,
      isSynced: isSynced ?? this.isSynced,
      localPath: localPath ?? this.localPath,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      episodeNumber: episodeNumber ?? this.episodeNumber,
      seriesId: seriesId ?? this.seriesId,
      seriesName: seriesName ?? this.seriesName,
      seasonCount: seasonCount ?? this.seasonCount,
      episodeCount: episodeCount ?? this.episodeCount,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        overview,
        parentId,
        year,
        premiereDate,
        communityRating,
        officialRating,
        runTimeTicks,
        genres,
        imageTag,
        backdropImageTag,
        isSynced,
        localPath,
        seasonNumber,
        episodeNumber,
        seriesId,
        seriesName,
        seasonCount,
        episodeCount,
      ];
}
