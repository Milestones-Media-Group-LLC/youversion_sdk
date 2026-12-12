import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Output format supported by `GET /v1/bibles/{bible_id}/passages/{passage_id}`.
enum PassageFormat {
  text('text'),
  html('html');

  const PassageFormat(this.wireValue);

  /// Wire string value (`text` or `html`).
  final String wireValue;

  /// Parses [raw] into a [PassageFormat], or `null` if unknown.
  static PassageFormat? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Rendered Bible passage text or HTML returned by the passages endpoint.
@immutable
final class Passage {
  /// Creates an immutable [Passage].
  const Passage({this.id, this.content, this.reference});

  /// Parses a [Passage] from JSON.
  factory Passage.fromJson(Map<String, Object?> json) => Passage(
    id: readNullableString(json, 'id'),
    content: readNullableString(json, 'content'),
    reference: readNullableString(json, 'reference'),
  );

  final String? id;
  final String? content;
  final String? reference;

  /// Serializes this [Passage] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (content != null) 'content': content,
    if (reference != null) 'reference': reference,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Passage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          content == other.content &&
          reference == other.reference;

  @override
  int get hashCode => Object.hash(id, content, reference);
}
