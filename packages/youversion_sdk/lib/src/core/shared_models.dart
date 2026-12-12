import 'package:meta/meta.dart';

import 'json_parsers.dart';

/// Canonical Bible canon partition values returned by book and index schemas.
enum BibleCanon {
  oldTestament('old_testament'),
  newTestament('new_testament'),
  deuterocanon('deuterocanon');

  const BibleCanon(this.wireValue);

  /// Wire string value used in API requests and responses.
  final String wireValue;

  /// Parses [wireValue], returning `null` when [raw] is null or unrecognized.
  static BibleCanon? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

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

/// Bible version metadata shared across `bibles` and `organizations` domains.
///
/// All properties are optional to accommodate sparse projections via `fields[]`.
@immutable
final class Bible {
  /// Creates an immutable [Bible] model.
  const Bible({
    this.id,
    this.abbreviation,
    this.promotionalContent,
    this.copyright,
    this.info,
    this.publisherName,
    this.publisherUrl,
    this.languageTag,
    this.localizedAbbreviation,
    this.localizedTitle,
    this.title,
    this.books,
    this.youversionDeepLink,
    this.organizationId,
  });

  /// Parses a [Bible] from a JSON object.
  factory Bible.fromJson(Map<String, Object?> json) => Bible(
    id: readNullableInt(json, 'id'),
    abbreviation: readNullableString(json, 'abbreviation'),
    promotionalContent: readNullableString(json, 'promotional_content'),
    copyright: readNullableString(json, 'copyright'),
    info: readNullableString(json, 'info'),
    publisherName: readNullableString(json, 'publisher_name'),
    publisherUrl: readNullableString(json, 'publisher_url'),
    languageTag: readNullableString(json, 'language_tag'),
    localizedAbbreviation: readNullableString(json, 'localized_abbreviation'),
    localizedTitle: readNullableString(json, 'localized_title'),
    title: readNullableString(json, 'title'),
    books: readNullableStringList(json, 'books'),
    youversionDeepLink: readNullableString(json, 'youversion_deep_link'),
    organizationId: readNullableString(json, 'organization_id'),
  );

  final int? id;
  final String? abbreviation;
  final String? promotionalContent;
  final String? copyright;
  final String? info;
  final String? publisherName;
  final String? publisherUrl;
  final String? languageTag;
  final String? localizedAbbreviation;
  final String? localizedTitle;
  final String? title;
  final List<String>? books;
  final String? youversionDeepLink;
  final String? organizationId;

  /// Serializes non-null fields to a JSON-compatible map.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (abbreviation != null) 'abbreviation': abbreviation,
    if (promotionalContent != null) 'promotional_content': promotionalContent,
    if (copyright != null) 'copyright': copyright,
    if (info != null) 'info': info,
    if (publisherName != null) 'publisher_name': publisherName,
    if (publisherUrl != null) 'publisher_url': publisherUrl,
    if (languageTag != null) 'language_tag': languageTag,
    if (localizedAbbreviation != null)
      'localized_abbreviation': localizedAbbreviation,
    if (localizedTitle != null) 'localized_title': localizedTitle,
    if (title != null) 'title': title,
    if (books != null) 'books': books,
    if (youversionDeepLink != null) 'youversion_deep_link': youversionDeepLink,
    if (organizationId != null) 'organization_id': organizationId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Bible &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          abbreviation == other.abbreviation &&
          promotionalContent == other.promotionalContent &&
          copyright == other.copyright &&
          info == other.info &&
          publisherName == other.publisherName &&
          publisherUrl == other.publisherUrl &&
          languageTag == other.languageTag &&
          localizedAbbreviation == other.localizedAbbreviation &&
          localizedTitle == other.localizedTitle &&
          title == other.title &&
          listEquals(books, other.books) &&
          youversionDeepLink == other.youversionDeepLink &&
          organizationId == other.organizationId;

  @override
  int get hashCode => Object.hash(
    id,
    abbreviation,
    promotionalContent,
    copyright,
    info,
    publisherName,
    publisherUrl,
    languageTag,
    localizedAbbreviation,
    localizedTitle,
    title,
    hashList(books),
    youversionDeepLink,
    organizationId,
  );
}

/// Verse structural entry within a [Chapter] or verse resource response.
@immutable
final class Verse {
  /// Creates an immutable [Verse].
  const Verse({this.id, this.passageId, this.title});

  /// Parses a [Verse] from a JSON object.
  factory Verse.fromJson(Map<String, Object?> json) => Verse(
    id: readNullableString(json, 'id'),
    passageId: readNullableString(json, 'passage_id'),
    title: readNullableString(json, 'title'),
  );

  final String? id;
  final String? passageId;
  final String? title;

  /// Serializes this [Verse] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (passageId != null) 'passage_id': passageId,
    if (title != null) 'title': title,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Verse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          passageId == other.passageId &&
          title == other.title;

  @override
  int get hashCode => Object.hash(id, passageId, title);
}

/// Chapter metadata shared across `bibles` and `audio_bibles` domains.
@immutable
final class Chapter {
  /// Creates an immutable [Chapter].
  const Chapter({this.id, this.passageId, this.title, this.verses});

  /// Parses a [Chapter] from a JSON object.
  factory Chapter.fromJson(Map<String, Object?> json) => Chapter(
    id: readNullableString(json, 'id'),
    passageId: readNullableString(json, 'passage_id'),
    title: readNullableString(json, 'title'),
    verses: readNullableModelList<Verse>(json, 'verses', Verse.fromJson),
  );

  final String? id;
  final String? passageId;
  final String? title;
  final List<Verse>? verses;

  /// Serializes this [Chapter] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (passageId != null) 'passage_id': passageId,
    if (title != null) 'title': title,
    if (verses != null)
      'verses': <Map<String, Object?>>[for (final v in verses!) v.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Chapter &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          passageId == other.passageId &&
          title == other.title &&
          listEquals(verses, other.verses);

  @override
  int get hashCode => Object.hash(id, passageId, title, hashList(verses));
}

/// Introductory passage descriptor attached to a [Book].
@immutable
final class BookIntro {
  /// Creates an immutable [BookIntro].
  const BookIntro({this.id, this.passageId, this.title});

  /// Parses a [BookIntro] from a JSON object.
  factory BookIntro.fromJson(Map<String, Object?> json) => BookIntro(
    id: readNullableString(json, 'id'),
    passageId: readNullableString(json, 'passage_id'),
    title: readNullableString(json, 'title'),
  );

  final String? id;
  final String? passageId;
  final String? title;

  /// Serializes this [BookIntro] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (passageId != null) 'passage_id': passageId,
    if (title != null) 'title': title,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookIntro &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          passageId == other.passageId &&
          title == other.title;

  @override
  int get hashCode => Object.hash(id, passageId, title);
}

/// Book metadata shared across `bibles` and `audio_bibles` domains.
@immutable
final class Book {
  /// Creates an immutable [Book].
  const Book({
    this.id,
    this.title,
    this.fullTitle,
    this.abbreviation,
    this.canon,
    this.chapters,
    this.intro,
  });

  /// Parses a [Book] from a JSON object.
  factory Book.fromJson(Map<String, Object?> json) => Book(
    id: readNullableString(json, 'id'),
    title: readNullableString(json, 'title'),
    fullTitle: readNullableString(json, 'full_title'),
    abbreviation: readNullableString(json, 'abbreviation'),
    canon: BibleCanon.tryParse(readNullableString(json, 'canon')),
    chapters: readNullableModelList<Chapter>(
      json,
      'chapters',
      Chapter.fromJson,
    ),
    intro: json['intro'] == null
        ? null
        : BookIntro.fromJson(asJsonMap(json['intro'], context: 'intro')),
  );

  final String? id;
  final String? title;
  final String? fullTitle;
  final String? abbreviation;
  final BibleCanon? canon;
  final List<Chapter>? chapters;
  final BookIntro? intro;

  /// Serializes this [Book] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (title != null) 'title': title,
    if (fullTitle != null) 'full_title': fullTitle,
    if (abbreviation != null) 'abbreviation': abbreviation,
    if (canon != null) 'canon': canon!.wireValue,
    if (chapters != null)
      'chapters': <Map<String, Object?>>[for (final c in chapters!) c.toJson()],
    if (intro != null) 'intro': intro!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          fullTitle == other.fullTitle &&
          abbreviation == other.abbreviation &&
          canon == other.canon &&
          listEquals(chapters, other.chapters) &&
          intro == other.intro;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    fullTitle,
    abbreviation,
    canon,
    hashList(chapters),
    intro,
  );
}

/// Complete hierarchical index of a Bible or audio Bible.
@immutable
final class BibleIndex {
  /// Creates an immutable [BibleIndex].
  const BibleIndex({this.textDirection, this.books});

  /// Parses a [BibleIndex] from a JSON object.
  factory BibleIndex.fromJson(Map<String, Object?> json) => BibleIndex(
    textDirection: readNullableString(json, 'text_direction'),
    books: readNullableModelList<Book>(json, 'books', Book.fromJson),
  );

  final String? textDirection;
  final List<Book>? books;

  /// Serializes this [BibleIndex] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (textDirection != null) 'text_direction': textDirection,
    if (books != null)
      'books': <Map<String, Object?>>[for (final b in books!) b.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BibleIndex &&
          runtimeType == other.runtimeType &&
          textDirection == other.textDirection &&
          listEquals(books, other.books);

  @override
  int get hashCode => Object.hash(textDirection, hashList(books));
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
