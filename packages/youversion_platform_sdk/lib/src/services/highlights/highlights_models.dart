import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Bible passage highlight color entry (`Highlight`).
@immutable
final class Highlight {
  /// Creates an immutable [Highlight].
  const Highlight({
    required this.bibleId,
    required this.passageId,
    required this.color,
  });

  /// Parses a [Highlight] from JSON.
  factory Highlight.fromJson(Map<String, Object?> json) => Highlight(
    bibleId: readInt(json, 'bible_id'),
    passageId: readString(json, 'passage_id'),
    color: readString(json, 'color'),
  );

  final int bibleId;
  final String passageId;
  final String color;

  /// Serializes this [Highlight] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'bible_id': bibleId,
    'passage_id': passageId,
    'color': color,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Highlight &&
          runtimeType == other.runtimeType &&
          bibleId == other.bibleId &&
          passageId == other.passageId &&
          color == other.color;

  @override
  int get hashCode => Object.hash(bibleId, passageId, color);
}

/// Request payload for `POST /v1/highlights` (`HighlightCreateRequest`).
@immutable
final class HighlightCreateRequest {
  /// Creates a [HighlightCreateRequest].
  const HighlightCreateRequest({
    required this.requestId,
    required this.highlight,
  });

  /// Parses a [HighlightCreateRequest] from JSON.
  factory HighlightCreateRequest.fromJson(Map<String, Object?> json) =>
      HighlightCreateRequest(
        requestId: readString(json, 'request_id'),
        highlight: Highlight.fromJson(
          asJsonMap(json['highlight'], context: 'highlight'),
        ),
      );

  /// Idempotency UUID for the highlight creation request.
  final String requestId;

  /// Highlight properties to persist.
  final Highlight highlight;

  /// Serializes this request payload to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'request_id': requestId,
    'highlight': highlight.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HighlightCreateRequest &&
          runtimeType == other.runtimeType &&
          requestId == other.requestId &&
          highlight == other.highlight;

  @override
  int get hashCode => Object.hash(requestId, highlight);
}
