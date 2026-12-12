import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Audio stream formats returned by [AudioPlaybackSource].
enum AudioFormat {
  hls('hls'),
  mp3('mp3');

  const AudioFormat(this.wireValue);

  /// Wire string value (`hls` or `mp3`).
  final String wireValue;

  /// Parses [raw] into an [AudioFormat], or `null` if unknown.
  static AudioFormat? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Audio Bible collection item and detail model (`AudioBible`).
@immutable
final class AudioBible {
  /// Creates an immutable [AudioBible].
  AudioBible({
    required this.id,
    required this.stableId,
    required this.title,
    required this.dramatized,
    required this.hasTimings,
    this.copyright,
    this.organizationId,
    required List<int> bibleIds,
    required this.languageTag,
  }) : bibleIds = List<int>.unmodifiable(bibleIds);

  /// Parses an [AudioBible] from JSON.
  factory AudioBible.fromJson(Map<String, Object?> json) => AudioBible(
    id: readString(json, 'id'),
    stableId: readString(json, 'stable_id'),
    title: readString(json, 'title'),
    dramatized: readBool(json, 'dramatized'),
    hasTimings: readBool(json, 'has_timings'),
    copyright: readNullableString(json, 'copyright'),
    organizationId: readNullableString(json, 'organization_id'),
    bibleIds: readIntList(json, 'bible_ids'),
    languageTag: readString(json, 'language_tag'),
  );

  final String id;
  final String stableId;
  final String title;
  final bool dramatized;
  final bool hasTimings;
  final String? copyright;
  final String? organizationId;
  final List<int> bibleIds;
  final String languageTag;

  /// Serializes this [AudioBible] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'stable_id': stableId,
    'title': title,
    'dramatized': dramatized,
    'has_timings': hasTimings,
    'copyright': copyright,
    'organization_id': organizationId,
    'bible_ids': bibleIds,
    'language_tag': languageTag,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioBible &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          stableId == other.stableId &&
          title == other.title &&
          dramatized == other.dramatized &&
          hasTimings == other.hasTimings &&
          copyright == other.copyright &&
          organizationId == other.organizationId &&
          listEquals(bibleIds, other.bibleIds) &&
          languageTag == other.languageTag;

  @override
  int get hashCode => Object.hash(
    id,
    stableId,
    title,
    dramatized,
    hasTimings,
    copyright,
    organizationId,
    hashList(bibleIds),
    languageTag,
  );
}

/// Playback URL and format for an [AudioChapter].
@immutable
final class AudioPlaybackSource {
  /// Creates an immutable [AudioPlaybackSource].
  const AudioPlaybackSource({required this.url, this.format});

  /// Parses an [AudioPlaybackSource] from JSON.
  factory AudioPlaybackSource.fromJson(Map<String, Object?> json) =>
      AudioPlaybackSource(
        url: readString(json, 'url'),
        format: AudioFormat.tryParse(readNullableString(json, 'format')),
      );

  final String url;
  final AudioFormat? format;

  /// Serializes this playback source to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'url': url,
    if (format != null) 'format': format!.wireValue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioPlaybackSource &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          format == other.format;

  @override
  int get hashCode => Object.hash(url, format);
}

/// Synchronized verse timing span within an [AudioChapter].
@immutable
final class AudioTiming {
  /// Creates an immutable [AudioTiming].
  const AudioTiming({
    required this.passageId,
    required this.startMs,
    required this.endMs,
  });

  /// Parses an [AudioTiming] from JSON.
  factory AudioTiming.fromJson(Map<String, Object?> json) => AudioTiming(
    passageId: readString(json, 'passage_id'),
    startMs: readInt(json, 'start_ms'),
    endMs: readInt(json, 'end_ms'),
  );

  final String passageId;
  final int startMs;
  final int endMs;

  /// Serializes this timing span to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'passage_id': passageId,
    'start_ms': startMs,
    'end_ms': endMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioTiming &&
          runtimeType == other.runtimeType &&
          passageId == other.passageId &&
          startMs == other.startMs &&
          endMs == other.endMs;

  @override
  int get hashCode => Object.hash(passageId, startMs, endMs);
}

/// Audio playback metadata and verse timings for a single chapter.
@immutable
final class AudioChapter {
  /// Creates an immutable [AudioChapter].
  AudioChapter({
    required this.id,
    required this.passageId,
    required this.durationMs,
    required List<AudioPlaybackSource> playbackSources,
    List<AudioTiming>? timings,
  }) : playbackSources = List<AudioPlaybackSource>.unmodifiable(
         playbackSources,
       ),
       timings = timings == null
           ? null
           : List<AudioTiming>.unmodifiable(timings);

  /// Parses an [AudioChapter] from JSON.
  factory AudioChapter.fromJson(Map<String, Object?> json) => AudioChapter(
    id: readString(json, 'id'),
    passageId: readString(json, 'passage_id'),
    durationMs: readInt(json, 'duration_ms'),
    playbackSources: readModelList<AudioPlaybackSource>(
      json,
      'playback_sources',
      AudioPlaybackSource.fromJson,
    ),
    timings: readNullableModelList<AudioTiming>(
      json,
      'timings',
      AudioTiming.fromJson,
    ),
  );

  final String id;
  final String passageId;
  final int durationMs;
  final List<AudioPlaybackSource> playbackSources;
  final List<AudioTiming>? timings;

  /// Serializes this [AudioChapter] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'passage_id': passageId,
    'duration_ms': durationMs,
    'playback_sources': <Map<String, Object?>>[
      for (final src in playbackSources) src.toJson(),
    ],
    'timings': timings == null
        ? null
        : <Map<String, Object?>>[
            for (final timing in timings!) timing.toJson(),
          ],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioChapter &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          passageId == other.passageId &&
          durationMs == other.durationMs &&
          listEquals(playbackSources, other.playbackSources) &&
          listEquals(timings, other.timings);

  @override
  int get hashCode => Object.hash(
    id,
    passageId,
    durationMs,
    hashList(playbackSources),
    hashList(timings),
  );
}
