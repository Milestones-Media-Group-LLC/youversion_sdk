import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';
import '../../core/shared_models.dart';

/// Query classification hint accepted by verse and unified search endpoints.
enum SearchUserIntent {
  unknown('unknown'),
  topical('topical'),
  text('text'),
  reference('reference');

  const SearchUserIntent(this.wireValue);

  /// Wire string value.
  final String wireValue;

  /// Parses [raw] into [SearchUserIntent], or `null` if unknown.
  static SearchUserIntent? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Autocomplete / trending query suggestion (`SearchQuery`).
@immutable
final class SearchQuerySuggestion {
  /// Creates an immutable [SearchQuerySuggestion].
  const SearchQuerySuggestion({required this.text, this.source});

  /// Parses a [SearchQuerySuggestion] from JSON.
  factory SearchQuerySuggestion.fromJson(Map<String, Object?> json) =>
      SearchQuerySuggestion(
        text: readString(json, 'text'),
        source: readNullableString(json, 'source'),
      );

  final String text;
  final String? source;

  /// Serializes this suggestion to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'text': text,
    if (source != null) 'source': source,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchQuerySuggestion &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          source == other.source;

  @override
  int get hashCode => Object.hash(text, source);
}

/// Verse hit returned by verse/unified search (`SearchResultVerse`).
@immutable
final class SearchResultVerse {
  /// Creates an immutable [SearchResultVerse].
  const SearchResultVerse({required this.reference});

  /// Parses a [SearchResultVerse] from JSON.
  factory SearchResultVerse.fromJson(Map<String, Object?> json) =>
      SearchResultVerse(reference: readString(json, 'reference'));

  /// Passage USFM reference (e.g. `"JHN.3.16"`).
  final String reference;

  /// Serializes this result to JSON.
  Map<String, Object?> toJson() => <String, Object?>{'reference': reference};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchResultVerse &&
          runtimeType == other.runtimeType &&
          reference == other.reference;

  @override
  int get hashCode => reference.hashCode;
}

/// Topic hit returned by topic/unified search (`SearchResultTopic`).
@immutable
final class SearchResultTopic {
  /// Creates an immutable [SearchResultTopic].
  SearchResultTopic({
    this.id,
    required this.text,
    required List<String> subtopics,
  }) : subtopics = List<String>.unmodifiable(subtopics);

  /// Parses a [SearchResultTopic] from JSON.
  factory SearchResultTopic.fromJson(Map<String, Object?> json) =>
      SearchResultTopic(
        id: readNullableInt(json, 'id'),
        text: readString(json, 'text'),
        subtopics: readStringList(json, 'subtopics'),
      );

  final int? id;
  final String text;
  final List<String> subtopics;

  /// Serializes this topic result to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'text': text,
    'subtopics': subtopics,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchResultTopic &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          text == other.text &&
          listEquals(subtopics, other.subtopics);

  @override
  int get hashCode => Object.hash(id, text, hashList(subtopics));
}

/// Image hit returned by image/unified search (`SearchResultImage`).
@immutable
final class SearchResultImage {
  /// Creates an immutable [SearchResultImage].
  const SearchResultImage({required this.id, required this.passageId});

  /// Parses a [SearchResultImage] from JSON.
  factory SearchResultImage.fromJson(Map<String, Object?> json) =>
      SearchResultImage(
        id: readString(json, 'id'),
        passageId: readString(json, 'passage_id'),
      );

  final String id;
  final String passageId;

  /// Serializes this image result to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'passage_id': passageId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchResultImage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          passageId == other.passageId;

  @override
  int get hashCode => Object.hash(id, passageId);
}

/// Video hit returned by unified search (`SearchResultVideo`).
@immutable
final class SearchResultVideo {
  /// Creates an immutable [SearchResultVideo].
  const SearchResultVideo({required this.id});

  /// Parses a [SearchResultVideo] from JSON.
  factory SearchResultVideo.fromJson(Map<String, Object?> json) =>
      SearchResultVideo(id: readString(json, 'id'));

  final String id;

  /// Serializes this video result to JSON.
  Map<String, Object?> toJson() => <String, Object?>{'id': id};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchResultVideo &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Response from `GET /v1/search-verses` (`SearchVerses`).
@immutable
final class SearchVersesResponse {
  /// Creates an immutable [SearchVersesResponse].
  SearchVersesResponse({
    required List<SearchResultVerse> verses,
    this.userIntent,
    required List<String> didYouMean,
    this.searchInsteadFor,
    this.nextPageToken,
  }) : verses = List<SearchResultVerse>.unmodifiable(verses),
       didYouMean = List<String>.unmodifiable(didYouMean);

  /// Parses a [SearchVersesResponse] from JSON.
  factory SearchVersesResponse.fromJson(Map<String, Object?> json) =>
      SearchVersesResponse(
        verses: readModelList<SearchResultVerse>(
          json,
          'verses',
          SearchResultVerse.fromJson,
        ),
        userIntent: readNullableString(json, 'user_intent'),
        didYouMean: readStringList(json, 'did_you_mean'),
        searchInsteadFor: readNullableString(json, 'search_instead_for'),
        nextPageToken: readNullableString(json, 'next_page_token'),
      );

  final List<SearchResultVerse> verses;
  final String? userIntent;
  final List<String> didYouMean;
  final String? searchInsteadFor;
  final String? nextPageToken;

  /// Serializes this response to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'verses': <Map<String, Object?>>[for (final v in verses) v.toJson()],
    'user_intent': userIntent,
    'did_you_mean': didYouMean,
    'search_instead_for': searchInsteadFor,
    if (nextPageToken != null) 'next_page_token': nextPageToken,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchVersesResponse &&
          runtimeType == other.runtimeType &&
          listEquals(verses, other.verses) &&
          userIntent == other.userIntent &&
          listEquals(didYouMean, other.didYouMean) &&
          searchInsteadFor == other.searchInsteadFor &&
          nextPageToken == other.nextPageToken;

  @override
  int get hashCode => Object.hash(
    hashList(verses),
    userIntent,
    hashList(didYouMean),
    searchInsteadFor,
    nextPageToken,
  );
}

/// Response from `GET /v1/search-topics` (`SearchTopics`).
@immutable
final class SearchTopicsResponse {
  /// Creates an immutable [SearchTopicsResponse].
  SearchTopicsResponse({
    required List<SearchResultTopic> topics,
    required List<String> didYouMean,
    this.searchInsteadFor,
    required this.totalSize,
  }) : topics = List<SearchResultTopic>.unmodifiable(topics),
       didYouMean = List<String>.unmodifiable(didYouMean);

  /// Parses a [SearchTopicsResponse] from JSON.
  factory SearchTopicsResponse.fromJson(Map<String, Object?> json) =>
      SearchTopicsResponse(
        topics: readModelList<SearchResultTopic>(
          json,
          'topics',
          SearchResultTopic.fromJson,
        ),
        didYouMean: readStringList(json, 'did_you_mean'),
        searchInsteadFor: readNullableString(json, 'search_instead_for'),
        totalSize: readInt(json, 'total_size'),
      );

  final List<SearchResultTopic> topics;
  final List<String> didYouMean;
  final String? searchInsteadFor;
  final int totalSize;

  /// Serializes this response to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'topics': <Map<String, Object?>>[for (final t in topics) t.toJson()],
    'did_you_mean': didYouMean,
    'search_instead_for': searchInsteadFor,
    'total_size': totalSize,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchTopicsResponse &&
          runtimeType == other.runtimeType &&
          listEquals(topics, other.topics) &&
          listEquals(didYouMean, other.didYouMean) &&
          searchInsteadFor == other.searchInsteadFor &&
          totalSize == other.totalSize;

  @override
  int get hashCode => Object.hash(
    hashList(topics),
    hashList(didYouMean),
    searchInsteadFor,
    totalSize,
  );
}

/// Response from `GET /v1/search-images` (`SearchImages`).
@immutable
final class SearchImagesResponse {
  /// Creates an immutable [SearchImagesResponse].
  SearchImagesResponse({
    required List<SearchResultImage> images,
    this.nextPageToken,
  }) : images = List<SearchResultImage>.unmodifiable(images);

  /// Parses a [SearchImagesResponse] from JSON.
  factory SearchImagesResponse.fromJson(Map<String, Object?> json) =>
      SearchImagesResponse(
        images: readModelList<SearchResultImage>(
          json,
          'images',
          SearchResultImage.fromJson,
        ),
        nextPageToken: readNullableString(json, 'next_page_token'),
      );

  final List<SearchResultImage> images;
  final String? nextPageToken;

  /// Serializes this response to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'images': <Map<String, Object?>>[for (final img in images) img.toJson()],
    if (nextPageToken != null) 'next_page_token': nextPageToken,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchImagesResponse &&
          runtimeType == other.runtimeType &&
          listEquals(images, other.images) &&
          nextPageToken == other.nextPageToken;

  @override
  int get hashCode => Object.hash(hashList(images), nextPageToken);
}

/// Response from `GET /v1/search-videos` (`SearchVideos`).
@immutable
final class SearchVideosResponse {
  /// Creates an immutable [SearchVideosResponse].
  SearchVideosResponse({
    required List<Video> videos,
    this.userIntent,
    required List<String> didYouMean,
    this.searchInsteadFor,
    this.nextPageToken,
  }) : videos = List<Video>.unmodifiable(videos),
       didYouMean = List<String>.unmodifiable(didYouMean);

  /// Parses a [SearchVideosResponse] from JSON.
  factory SearchVideosResponse.fromJson(Map<String, Object?> json) =>
      SearchVideosResponse(
        videos: readModelList<Video>(json, 'videos', Video.fromJson),
        userIntent: readNullableString(json, 'user_intent'),
        didYouMean: readStringList(json, 'did_you_mean'),
        searchInsteadFor: readNullableString(json, 'search_instead_for'),
        nextPageToken: readNullableString(json, 'next_page_token'),
      );

  final List<Video> videos;
  final String? userIntent;
  final List<String> didYouMean;
  final String? searchInsteadFor;
  final String? nextPageToken;

  /// Serializes this response to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'videos': <Map<String, Object?>>[for (final v in videos) v.toJson()],
    'user_intent': userIntent,
    'did_you_mean': didYouMean,
    'search_instead_for': searchInsteadFor,
    if (nextPageToken != null) 'next_page_token': nextPageToken,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchVideosResponse &&
          runtimeType == other.runtimeType &&
          listEquals(videos, other.videos) &&
          userIntent == other.userIntent &&
          listEquals(didYouMean, other.didYouMean) &&
          searchInsteadFor == other.searchInsteadFor &&
          nextPageToken == other.nextPageToken;

  @override
  int get hashCode => Object.hash(
    hashList(videos),
    userIntent,
    hashList(didYouMean),
    searchInsteadFor,
    nextPageToken,
  );
}

/// Response from `GET /v1/search-unified` (`SearchUnified`).
@immutable
final class SearchUnifiedResponse {
  /// Creates an immutable [SearchUnifiedResponse].
  SearchUnifiedResponse({
    List<SearchResultVerse> verses = const <SearchResultVerse>[],
    List<SearchResultTopic> topics = const <SearchResultTopic>[],
    List<SearchResultImage> images = const <SearchResultImage>[],
    List<SearchResultVideo> videos = const <SearchResultVideo>[],
    this.userIntent,
    List<String> didYouMean = const <String>[],
    this.searchInsteadFor,
  }) : verses = List<SearchResultVerse>.unmodifiable(verses),
       topics = List<SearchResultTopic>.unmodifiable(topics),
       images = List<SearchResultImage>.unmodifiable(images),
       videos = List<SearchResultVideo>.unmodifiable(videos),
       didYouMean = List<String>.unmodifiable(didYouMean);

  /// Parses a [SearchUnifiedResponse] from JSON.
  factory SearchUnifiedResponse.fromJson(Map<String, Object?> json) =>
      SearchUnifiedResponse(
        verses: readModelList<SearchResultVerse>(
          json,
          'verses',
          SearchResultVerse.fromJson,
        ),
        topics: readModelList<SearchResultTopic>(
          json,
          'topics',
          SearchResultTopic.fromJson,
        ),
        images: readModelList<SearchResultImage>(
          json,
          'images',
          SearchResultImage.fromJson,
        ),
        videos: readModelList<SearchResultVideo>(
          json,
          'videos',
          SearchResultVideo.fromJson,
        ),
        userIntent: readNullableString(json, 'user_intent'),
        didYouMean: readStringList(json, 'did_you_mean'),
        searchInsteadFor: readNullableString(json, 'search_instead_for'),
      );

  final List<SearchResultVerse> verses;
  final List<SearchResultTopic> topics;
  final List<SearchResultImage> images;
  final List<SearchResultVideo> videos;
  final String? userIntent;
  final List<String> didYouMean;
  final String? searchInsteadFor;

  /// Serializes this unified response to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'verses': <Map<String, Object?>>[for (final v in verses) v.toJson()],
    'topics': <Map<String, Object?>>[for (final t in topics) t.toJson()],
    'images': <Map<String, Object?>>[for (final i in images) i.toJson()],
    'videos': <Map<String, Object?>>[for (final v in videos) v.toJson()],
    'user_intent': userIntent,
    'did_you_mean': didYouMean,
    'search_instead_for': searchInsteadFor,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchUnifiedResponse &&
          runtimeType == other.runtimeType &&
          listEquals(verses, other.verses) &&
          listEquals(topics, other.topics) &&
          listEquals(images, other.images) &&
          listEquals(videos, other.videos) &&
          userIntent == other.userIntent &&
          listEquals(didYouMean, other.didYouMean) &&
          searchInsteadFor == other.searchInsteadFor;

  @override
  int get hashCode => Object.hash(
    hashList(verses),
    hashList(topics),
    hashList(images),
    hashList(videos),
    userIntent,
    hashList(didYouMean),
    searchInsteadFor,
  );
}
