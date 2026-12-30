import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Content license agreement metadata (`License`).
@immutable
final class License {
  /// Creates an immutable [License].
  const License({
    this.id,
    this.name,
    this.version,
    this.organizationId,
    this.html,
    this.bibleIds,
    this.contentTypes,
    this.uri,
    this.agreedDt,
    this.yvpUserId,
  });

  /// Parses a [License] from JSON.
  factory License.fromJson(Map<String, Object?> json) => License(
    id: readNullableInt(json, 'id'),
    name: readNullableString(json, 'name'),
    version: readNullableInt(json, 'version'),
    organizationId: readNullableString(json, 'organization_id'),
    html: readNullableString(json, 'html'),
    bibleIds: readNullableIntList(json, 'bible_ids'),
    contentTypes: readNullableIntMap(json, 'content_types'),
    uri: readNullableString(json, 'uri'),
    agreedDt: readNullableDateTime(json, 'agreed_dt'),
    yvpUserId: readNullableString(json, 'yvp_user_id'),
  );

  final int? id;
  final String? name;
  final int? version;
  final String? organizationId;
  final String? html;
  final List<int>? bibleIds;
  final Map<String, int>? contentTypes;
  final String? uri;
  final DateTime? agreedDt;
  final String? yvpUserId;

  /// Serializes this [License] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (name != null) 'name': name,
    if (version != null) 'version': version,
    if (organizationId != null) 'organization_id': organizationId,
    if (html != null) 'html': html,
    if (bibleIds != null) 'bible_ids': bibleIds,
    if (contentTypes != null) 'content_types': contentTypes,
    if (uri != null) 'uri': uri,
    if (agreedDt != null) 'agreed_dt': agreedDt!.toUtc().toIso8601String(),
    if (yvpUserId != null) 'yvp_user_id': yvpUserId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is License &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          version == other.version &&
          organizationId == other.organizationId &&
          html == other.html &&
          listEquals(bibleIds, other.bibleIds) &&
          mapEquals(contentTypes, other.contentTypes) &&
          uri == other.uri &&
          agreedDt == other.agreedDt &&
          yvpUserId == other.yvpUserId;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    version,
    organizationId,
    html,
    hashList(bibleIds),
    hashMap(contentTypes),
    uri,
    agreedDt,
    yvpUserId,
  );
}
