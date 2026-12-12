import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Font asset container format returned by [FontSource].
enum FontFormat {
  woff2('woff2'),
  ttf('ttf');

  const FontFormat(this.wireValue);

  /// Wire string value (`woff2` or `ttf`).
  final String wireValue;

  /// Parses [raw] into a [FontFormat], or `null` if unknown.
  static FontFormat? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Font face style returned by [FontVariant].
enum FontStyle {
  normal('normal'),
  italic('italic');

  const FontStyle(this.wireValue);

  /// Wire string value (`normal` or `italic`).
  final String wireValue;

  /// Parses [raw] into a [FontStyle], or `null` if unknown.
  static FontStyle? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Downloadable font binary source (`FontSource`).
@immutable
final class FontSource {
  /// Creates an immutable [FontSource].
  const FontSource({this.format, required this.url});

  /// Parses a [FontSource] from JSON.
  factory FontSource.fromJson(Map<String, Object?> json) => FontSource(
    format: FontFormat.tryParse(readNullableString(json, 'format')),
    url: readString(json, 'url'),
  );

  final FontFormat? format;
  final String url;

  /// Serializes this [FontSource] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (format != null) 'format': format!.wireValue,
    'url': url,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FontSource &&
          runtimeType == other.runtimeType &&
          format == other.format &&
          url == other.url;

  @override
  int get hashCode => Object.hash(format, url);
}

/// Weight and style variant for a [FontFamily] (`FontVariant`).
@immutable
final class FontVariant {
  /// Creates an immutable [FontVariant].
  FontVariant({
    required this.weight,
    this.style,
    required List<FontSource> sources,
  }) : sources = List<FontSource>.unmodifiable(sources);

  /// Parses a [FontVariant] from JSON.
  factory FontVariant.fromJson(Map<String, Object?> json) => FontVariant(
    weight: readInt(json, 'weight'),
    style: FontStyle.tryParse(readNullableString(json, 'style')),
    sources: readModelList<FontSource>(json, 'sources', FontSource.fromJson),
  );

  final int weight;
  final FontStyle? style;
  final List<FontSource> sources;

  /// Serializes this [FontVariant] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'weight': weight,
    if (style != null) 'style': style!.wireValue,
    'sources': <Map<String, Object?>>[for (final s in sources) s.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FontVariant &&
          runtimeType == other.runtimeType &&
          weight == other.weight &&
          style == other.style &&
          listEquals(sources, other.sources);

  @override
  int get hashCode => Object.hash(weight, style, hashList(sources));
}

/// Platform-supported font family (`Font`).
@immutable
final class FontFamily {
  /// Creates an immutable [FontFamily].
  FontFamily({
    required this.id,
    required this.slug,
    required this.family,
    required List<FontVariant> variants,
  }) : variants = List<FontVariant>.unmodifiable(variants);

  /// Parses a [FontFamily] from JSON.
  factory FontFamily.fromJson(Map<String, Object?> json) => FontFamily(
    id: readInt(json, 'id'),
    slug: readString(json, 'slug'),
    family: readString(json, 'family'),
    variants: readModelList<FontVariant>(
      json,
      'variants',
      FontVariant.fromJson,
    ),
  );

  final int id;
  final String slug;
  final String family;
  final List<FontVariant> variants;

  /// Serializes this [FontFamily] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'slug': slug,
    'family': family,
    'variants': <Map<String, Object?>>[for (final v in variants) v.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FontFamily &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          slug == other.slug &&
          family == other.family &&
          listEquals(variants, other.variants);

  @override
  int get hashCode => Object.hash(id, slug, family, hashList(variants));
}
