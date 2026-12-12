import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// User-granted permissions scoped to a specific YouVersion app (`Permissions`).
@immutable
final class AppPermissions {
  /// Creates an immutable [AppPermissions] response.
  AppPermissions({required List<String> permissions})
    : permissions = List<String>.unmodifiable(permissions);

  /// Parses [AppPermissions] from JSON.
  factory AppPermissions.fromJson(Map<String, Object?> json) =>
      AppPermissions(permissions: readStringList(json, 'permissions'));

  /// Granted permission scopes (e.g. `['highlights']`).
  final List<String> permissions;

  /// Serializes this [AppPermissions] object to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'permissions': permissions,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPermissions &&
          runtimeType == other.runtimeType &&
          listEquals(permissions, other.permissions);

  @override
  int get hashCode => hashList(permissions);
}
