import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Visibility status of a user note.
enum NoteStatus {
  private('private'),
  public('public');

  const NoteStatus(this.wireValue);

  /// Wire string value (`private` or `public`).
  final String wireValue;

  /// Parses [raw] into a [NoteStatus], defaulting to [NoteStatus.private].
  static NoteStatus fromWire(String? raw) {
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    throw FormatException('Invalid NoteStatus "$raw".');
  }
}

/// Passage reference attached to a [Note] (`NotePassage`).
@immutable
final class NotePassage {
  /// Creates an immutable [NotePassage].
  const NotePassage({required this.bibleId, required this.passageId});

  /// Parses a [NotePassage] from JSON.
  factory NotePassage.fromJson(Map<String, Object?> json) => NotePassage(
    bibleId: readInt(json, 'bible_id'),
    passageId: readString(json, 'passage_id'),
  );

  final int bibleId;
  final String passageId;

  /// Serializes this [NotePassage] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'bible_id': bibleId,
    'passage_id': passageId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotePassage &&
          runtimeType == other.runtimeType &&
          bibleId == other.bibleId &&
          passageId == other.passageId;

  @override
  int get hashCode => Object.hash(bibleId, passageId);
}

/// User Bible study note (`Note`).
@immutable
final class Note {
  /// Creates an immutable [Note].
  Note({
    required this.id,
    this.title,
    required this.content,
    this.color,
    this.passage,
    this.languageTag,
    List<String>? tags,
    required this.status,
    this.createdDt,
    this.updatedDt,
  }) : tags = tags == null ? null : List<String>.unmodifiable(tags);

  /// Parses a [Note] from JSON.
  factory Note.fromJson(Map<String, Object?> json) => Note(
    id: readString(json, 'id'),
    title: readNullableString(json, 'title'),
    content: readString(json, 'content'),
    color: readNullableString(json, 'color'),
    passage: json['passage'] == null
        ? null
        : NotePassage.fromJson(asJsonMap(json['passage'], context: 'passage')),
    languageTag: readNullableString(json, 'language_tag'),
    tags: readNullableStringList(json, 'tags'),
    status: NoteStatus.fromWire(readString(json, 'status')),
    createdDt: readNullableDateTime(json, 'created_dt'),
    updatedDt: readNullableDateTime(json, 'updated_dt'),
  );

  final String id;
  final String? title;
  final String content;
  final String? color;
  final NotePassage? passage;
  final String? languageTag;
  final List<String>? tags;
  final NoteStatus status;
  final DateTime? createdDt;
  final DateTime? updatedDt;

  /// Serializes this [Note] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    if (title != null) 'title': title,
    'content': content,
    if (color != null) 'color': color,
    if (passage != null) 'passage': passage!.toJson(),
    if (languageTag != null) 'language_tag': languageTag,
    if (tags != null) 'tags': tags,
    'status': status.wireValue,
    if (createdDt != null) 'created_dt': createdDt!.toUtc().toIso8601String(),
    if (updatedDt != null) 'updated_dt': updatedDt!.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Note &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          content == other.content &&
          color == other.color &&
          passage == other.passage &&
          languageTag == other.languageTag &&
          listEquals(tags, other.tags) &&
          status == other.status &&
          createdDt == other.createdDt &&
          updatedDt == other.updatedDt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    content,
    color,
    passage,
    languageTag,
    hashList(tags),
    status,
    createdDt,
    updatedDt,
  );
}

/// Request payload for `POST /v1/notes` (`NoteCreateRequest`).
@immutable
final class NoteCreateRequest {
  /// Creates a [NoteCreateRequest].
  NoteCreateRequest({
    required this.requestId,
    this.title,
    required this.content,
    this.color,
    this.passage,
    this.languageTag,
    List<String>? tags,
    this.status = NoteStatus.private,
  }) : tags = tags == null ? null : List<String>.unmodifiable(tags);

  /// Parses a [NoteCreateRequest] from JSON.
  factory NoteCreateRequest.fromJson(Map<String, Object?> json) =>
      NoteCreateRequest(
        requestId: readString(json, 'request_id'),
        title: readNullableString(json, 'title'),
        content: readString(json, 'content'),
        color: readNullableString(json, 'color'),
        passage: json['passage'] == null
            ? null
            : NotePassage.fromJson(
                asJsonMap(json['passage'], context: 'passage'),
              ),
        languageTag: readNullableString(json, 'language_tag'),
        tags: readNullableStringList(json, 'tags'),
        status: NoteStatus.fromWire(readString(json, 'status')),
      );

  final String requestId;
  final String? title;
  final String content;
  final String? color;
  final NotePassage? passage;
  final String? languageTag;
  final List<String>? tags;
  final NoteStatus status;

  /// Serializes this create payload to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'request_id': requestId,
    if (title != null) 'title': title,
    'content': content,
    if (color != null) 'color': color,
    if (passage != null) 'passage': passage!.toJson(),
    if (languageTag != null) 'language_tag': languageTag,
    if (tags != null) 'tags': tags,
    'status': status.wireValue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteCreateRequest &&
          runtimeType == other.runtimeType &&
          requestId == other.requestId &&
          title == other.title &&
          content == other.content &&
          color == other.color &&
          passage == other.passage &&
          languageTag == other.languageTag &&
          listEquals(tags, other.tags) &&
          status == other.status;

  @override
  int get hashCode => Object.hash(
    requestId,
    title,
    content,
    color,
    passage,
    languageTag,
    hashList(tags),
    status,
  );
}

/// Partial update payload for `PATCH /v1/notes/{note_id}` (`NoteUpdateRequest`).
@immutable
final class NoteUpdateRequest {
  /// Creates a [NoteUpdateRequest].
  ///
  /// Use [clearTitle], [clearColor], [clearLanguageTag], or [clearTags] to
  /// explicitly emit `null` values in the PATCH JSON body.
  NoteUpdateRequest({
    this.title,
    this.content,
    this.color,
    this.passage,
    this.languageTag,
    List<String>? tags,
    this.status,
    this.clearTitle = false,
    this.clearColor = false,
    this.clearLanguageTag = false,
    this.clearTags = false,
  }) : tags = tags == null ? null : List<String>.unmodifiable(tags);

  final String? title;
  final String? content;
  final String? color;
  final NotePassage? passage;
  final String? languageTag;
  final List<String>? tags;
  final NoteStatus? status;

  final bool clearTitle;
  final bool clearColor;
  final bool clearLanguageTag;
  final bool clearTags;

  /// Serializes only explicitly specified or cleared fields to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (clearTitle) 'title': null else if (title != null) 'title': title,
    if (content != null) 'content': content,
    if (clearColor) 'color': null else if (color != null) 'color': color,
    if (passage != null) 'passage': passage!.toJson(),
    if (clearLanguageTag)
      'language_tag': null
    else if (languageTag != null)
      'language_tag': languageTag,
    if (clearTags) 'tags': null else if (tags != null) 'tags': tags,
    if (status != null) 'status': status!.wireValue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteUpdateRequest &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          content == other.content &&
          color == other.color &&
          passage == other.passage &&
          languageTag == other.languageTag &&
          listEquals(tags, other.tags) &&
          status == other.status &&
          clearTitle == other.clearTitle &&
          clearColor == other.clearColor &&
          clearLanguageTag == other.clearLanguageTag &&
          clearTags == other.clearTags;

  @override
  int get hashCode => Object.hash(
    title,
    content,
    color,
    passage,
    languageTag,
    hashList(tags),
    status,
    clearTitle,
    clearColor,
    clearLanguageTag,
    clearTags,
  );
}
