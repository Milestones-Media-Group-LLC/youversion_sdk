import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Verse-art image metadata (`Image`).
@immutable
final class VerseImage {
  /// Creates an immutable [VerseImage].
  const VerseImage({
    required this.id,
    required this.imageUrl,
    required this.passageId,
    required this.attribution,
    required this.languageTag,
    required this.width,
    required this.height,
    required this.aspectRatio,
  });

  /// Parses a [VerseImage] from JSON.
  factory VerseImage.fromJson(Map<String, Object?> json) => VerseImage(
    id: readString(json, 'id'),
    imageUrl: readString(json, 'image_url'),
    passageId: readString(json, 'passage_id'),
    attribution: readString(json, 'attribution'),
    languageTag: readString(json, 'language_tag'),
    width: readInt(json, 'width'),
    height: readInt(json, 'height'),
    aspectRatio: readDouble(json, 'aspect_ratio'),
  );

  final String id;
  final String imageUrl;
  final String passageId;
  final String attribution;
  final String languageTag;
  final int width;
  final int height;
  final double aspectRatio;

  /// Serializes this [VerseImage] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'image_url': imageUrl,
    'passage_id': passageId,
    'attribution': attribution,
    'language_tag': languageTag,
    'width': width,
    'height': height,
    'aspect_ratio': aspectRatio,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerseImage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          imageUrl == other.imageUrl &&
          passageId == other.passageId &&
          attribution == other.attribution &&
          languageTag == other.languageTag &&
          width == other.width &&
          height == other.height &&
          aspectRatio == other.aspectRatio;

  @override
  int get hashCode => Object.hash(
    id,
    imageUrl,
    passageId,
    attribution,
    languageTag,
    width,
    height,
    aspectRatio,
  );
}
