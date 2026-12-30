import 'package:meta/meta.dart';

import 'json_parsers.dart';

/// Media playback format returned across video endpoints.
enum MediaFormat {
  hls('hls'),
  webm('webm'),
  mp4('mp4'),
  mp3('mp3');

  const MediaFormat(this.wireValue);

  /// Wire string value (`hls`, `webm`, `mp4`, `mp3`).
  final String wireValue;

  /// Parses [wireValue], defaulting to `null` if unknown.
  static MediaFormat? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Video display orientation returned by video and search endpoints.
enum VideoOrientation {
  landscape('landscape'),
  portrait('portrait');

  const VideoOrientation(this.wireValue);

  /// Wire string value (`landscape`, `portrait`).
  final String wireValue;

  /// Parses [wireValue], returning `null` if missing or unrecognized.
  static VideoOrientation? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Thumbnail image metadata for a [Video].
@immutable
final class VideoThumbnail {
  /// Creates an immutable [VideoThumbnail].
  const VideoThumbnail({this.url, this.width, this.height});

  /// Parses a [VideoThumbnail] from JSON.
  factory VideoThumbnail.fromJson(Map<String, Object?> json) => VideoThumbnail(
    url: readNullableString(json, 'url'),
    width: readNullableInt(json, 'width'),
    height: readNullableInt(json, 'height'),
  );

  final String? url;
  final int? width;
  final int? height;

  /// Serializes this thumbnail to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (url != null) 'url': url,
    if (width != null) 'width': width,
    if (height != null) 'height': height,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoThumbnail &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(url, width, height);
}

/// Video stream playback source descriptor.
@immutable
final class VideoPlaybackSource {
  /// Creates an immutable [VideoPlaybackSource].
  const VideoPlaybackSource({required this.url, this.format});

  /// Parses a [VideoPlaybackSource] from JSON.
  factory VideoPlaybackSource.fromJson(Map<String, Object?> json) =>
      VideoPlaybackSource(
        url: readString(json, 'url'),
        format: MediaFormat.tryParse(readNullableString(json, 'format')),
      );

  final String url;
  final MediaFormat? format;

  /// Serializes this playback source to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'url': url,
    if (format != null) 'format': format!.wireValue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoPlaybackSource &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          format == other.format;

  @override
  int get hashCode => Object.hash(url, format);
}

/// Video resource shared across `videos` and `search` domains.
@immutable
final class Video {
  /// Creates an immutable [Video].
  Video({
    required this.id,
    this.organizationId,
    this.title,
    this.description,
    List<String>? passageIds,
    this.languageTag,
    this.runtime,
    this.orientation,
    this.thumbnail,
    List<VideoPlaybackSource> playbackSources = const <VideoPlaybackSource>[],
    List<VideoPlaybackSource> playbackPreviewSources =
        const <VideoPlaybackSource>[],
    this.shareUrl,
  }) : passageIds = passageIds == null
           ? null
           : List<String>.unmodifiable(passageIds),
       playbackSources = List<VideoPlaybackSource>.unmodifiable(
         playbackSources,
       ),
       playbackPreviewSources = List<VideoPlaybackSource>.unmodifiable(
         playbackPreviewSources,
       );

  /// Parses a [Video] from JSON.
  factory Video.fromJson(Map<String, Object?> json) => Video(
    id: readString(json, 'id'),
    organizationId: readNullableString(json, 'organization_id'),
    title: readNullableString(json, 'title'),
    description: readNullableString(json, 'description'),
    passageIds: readNullableStringList(json, 'passage_ids'),
    languageTag: readNullableString(json, 'language_tag'),
    runtime: readNullableInt(json, 'runtime'),
    orientation: VideoOrientation.tryParse(
      readNullableString(json, 'orientation'),
    ),
    thumbnail: json['thumbnail'] == null
        ? null
        : VideoThumbnail.fromJson(
            asJsonMap(json['thumbnail'], context: 'thumbnail'),
          ),
    playbackSources: readModelList<VideoPlaybackSource>(
      json,
      'playback_sources',
      VideoPlaybackSource.fromJson,
    ),
    playbackPreviewSources: readModelList<VideoPlaybackSource>(
      json,
      'playback_preview_sources',
      VideoPlaybackSource.fromJson,
    ),
    shareUrl: readNullableString(json, 'share_url'),
  );

  final String id;
  final String? organizationId;
  final String? title;
  final String? description;
  final List<String>? passageIds;
  final String? languageTag;
  final int? runtime;
  final VideoOrientation? orientation;
  final VideoThumbnail? thumbnail;
  final List<VideoPlaybackSource> playbackSources;
  final List<VideoPlaybackSource> playbackPreviewSources;
  final String? shareUrl;

  /// Serializes this [Video] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    if (organizationId != null) 'organization_id': organizationId,
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (passageIds != null) 'passage_ids': passageIds,
    if (languageTag != null) 'language_tag': languageTag,
    if (runtime != null) 'runtime': runtime,
    if (orientation != null) 'orientation': orientation!.wireValue,
    if (thumbnail != null) 'thumbnail': thumbnail!.toJson(),
    'playback_sources': <Map<String, Object?>>[
      for (final source in playbackSources) source.toJson(),
    ],
    'playback_preview_sources': <Map<String, Object?>>[
      for (final source in playbackPreviewSources) source.toJson(),
    ],
    if (shareUrl != null) 'share_url': shareUrl,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Video &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          title == other.title &&
          description == other.description &&
          listEquals(passageIds, other.passageIds) &&
          languageTag == other.languageTag &&
          runtime == other.runtime &&
          orientation == other.orientation &&
          thumbnail == other.thumbnail &&
          listEquals(playbackSources, other.playbackSources) &&
          listEquals(playbackPreviewSources, other.playbackPreviewSources) &&
          shareUrl == other.shareUrl;

  @override
  int get hashCode => Object.hash(
    id,
    organizationId,
    title,
    description,
    hashList(passageIds),
    languageTag,
    runtime,
    orientation,
    thumbnail,
    hashList(playbackSources),
    hashList(playbackPreviewSources),
    shareUrl,
  );
}
