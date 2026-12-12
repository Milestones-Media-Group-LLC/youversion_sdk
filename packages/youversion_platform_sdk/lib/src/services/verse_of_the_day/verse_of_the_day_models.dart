import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Verse of the Day entry for a specific day of the year (`VerseOfTheDay`).
@immutable
final class VerseOfTheDay {
  /// Creates an immutable [VerseOfTheDay].
  const VerseOfTheDay({
    required this.day,
    required this.passageId,
    this.imageId,
  });

  /// Parses a [VerseOfTheDay] from JSON.
  factory VerseOfTheDay.fromJson(Map<String, Object?> json) => VerseOfTheDay(
    day: readInt(json, 'day'),
    passageId: readString(json, 'passage_id'),
    imageId: readNullableString(json, 'image_id'),
  );

  final int day;
  final String passageId;
  final String? imageId;

  /// Serializes this [VerseOfTheDay] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'day': day,
    'passage_id': passageId,
    'image_id': imageId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerseOfTheDay &&
          runtimeType == other.runtimeType &&
          day == other.day &&
          passageId == other.passageId &&
          imageId == other.imageId;

  @override
  int get hashCode => Object.hash(day, passageId, imageId);
}
