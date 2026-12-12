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
