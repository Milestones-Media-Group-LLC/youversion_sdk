import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Lifecycle status of a registered YouVersion Platform application.
enum AppStatus {
  development('development'),
  live('live'),
  archived('archived');

  const AppStatus(this.wireValue);

  /// Wire string value.
  final String wireValue;

  /// Parses [raw] into an [AppStatus], or `null` if unknown.
  static AppStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Summary metadata for a YouVersion Platform application (`AppSummary`).
@immutable
final class AppSummary {
  /// Creates an immutable [AppSummary].
  const AppSummary({
    required this.appId,
    required this.name,
    this.description,
    this.websiteUrl,
    this.status,
  });

  /// Parses an [AppSummary] from JSON.
  factory AppSummary.fromJson(Map<String, Object?> json) => AppSummary(
    appId: readString(json, 'app_id'),
    name: readString(json, 'name'),
    description: readNullableString(json, 'description'),
    websiteUrl: readNullableString(json, 'website_url'),
    status: AppStatus.tryParse(readNullableString(json, 'status')),
  );

  final String appId;
  final String name;
  final String? description;
  final String? websiteUrl;
  final AppStatus? status;

  /// Serializes this [AppSummary] to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'app_id': appId,
    'name': name,
    if (description != null) 'description': description,
    if (websiteUrl != null) 'website_url': websiteUrl,
    if (status != null) 'status': status!.wireValue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSummary &&
          runtimeType == other.runtimeType &&
          appId == other.appId &&
          name == other.name &&
          description == other.description &&
          websiteUrl == other.websiteUrl &&
          status == other.status;

  @override
  int get hashCode => Object.hash(appId, name, description, websiteUrl, status);
}
