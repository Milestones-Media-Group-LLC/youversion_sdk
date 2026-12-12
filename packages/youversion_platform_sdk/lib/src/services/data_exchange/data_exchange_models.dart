import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Request payload for `POST /data-exchange/token`.
@immutable
final class DataExchangeTokenCreateRequest {
  /// Creates a token request declaring [requestedPermissions].
  DataExchangeTokenCreateRequest({required List<String> requestedPermissions})
    : requestedPermissions = List<String>.unmodifiable(requestedPermissions) {
    if (this.requestedPermissions.isEmpty) {
      throw ArgumentError.value(
        requestedPermissions,
        'requestedPermissions',
        'Must contain at least one requested permission.',
      );
    }
  }

  /// Parses a request from JSON.
  factory DataExchangeTokenCreateRequest.fromJson(Map<String, Object?> json) =>
      DataExchangeTokenCreateRequest(
        requestedPermissions: readStringList(json, 'requested_permissions'),
      );

  /// Permissions to present in the data exchange approval flow.
  final List<String> requestedPermissions;

  /// Serializes this request payload to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'requested_permissions': requestedPermissions,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeTokenCreateRequest &&
          runtimeType == other.runtimeType &&
          listEquals(requestedPermissions, other.requestedPermissions);

  @override
  int get hashCode => hashList(requestedPermissions);
}

/// Short-lived single-use data exchange token returned by
/// `POST /data-exchange/token`.
@immutable
final class DataExchangeToken {
  /// Creates an immutable [DataExchangeToken].
  const DataExchangeToken({
    required this.token,
    required this.tokenType,
    required this.expiresIn,
  });

  /// Parses a [DataExchangeToken] from JSON.
  factory DataExchangeToken.fromJson(Map<String, Object?> json) =>
      DataExchangeToken(
        token: readString(json, 'token'),
        tokenType: readString(json, 'token_type'),
        expiresIn: readInt(json, 'expires_in'),
      );

  /// Opaque single-use token.
  final String token;

  /// Token type (typically `"data_exchange"`).
  final String tokenType;

  /// Lifetime in seconds (typically `300`).
  final int expiresIn;

  /// Serializes this token to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'token': token,
    'token_type': tokenType,
    'expires_in': expiresIn,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeToken &&
          runtimeType == other.runtimeType &&
          token == other.token &&
          tokenType == other.tokenType &&
          expiresIn == other.expiresIn;

  @override
  int get hashCode => Object.hash(token, tokenType, expiresIn);
}

/// Outcome status appended to the app callback redirect URI.
enum DataExchangeCallbackStatus {
  granted('granted'),
  cancelled('cancelled'),
  error('error');

  const DataExchangeCallbackStatus(this.wireValue);

  /// Wire string value in `data_exchange_status`.
  final String wireValue;

  /// Parses [raw] into a [DataExchangeCallbackStatus], or `null` if unknown.
  static DataExchangeCallbackStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Parsed query parameters from a `/data-exchange` `303 See Other` redirect.
@immutable
final class DataExchangeCallbackResult {
  /// Creates a [DataExchangeCallbackResult].
  DataExchangeCallbackResult({
    this.status,
    List<String> grantedPermissions = const <String>[],
    List<String> deniedPermissions = const <String>[],
    this.error,
    this.errorDescription,
  }) : grantedPermissions = List<String>.unmodifiable(grantedPermissions),
       deniedPermissions = List<String>.unmodifiable(deniedPermissions);

  /// Extracts callback status and permission lists from a redirect [Uri].
  factory DataExchangeCallbackResult.fromUri(Uri callbackUri) {
    final params = callbackUri.queryParametersAll;
    return DataExchangeCallbackResult(
      status: DataExchangeCallbackStatus.tryParse(
        callbackUri.queryParameters['data_exchange_status'],
      ),
      grantedPermissions: _splitPermissions(params['granted_permissions']),
      deniedPermissions: _splitPermissions(params['denied_permissions']),
      error: callbackUri.queryParameters['error'],
      errorDescription: callbackUri.queryParameters['error_description'],
    );
  }

  final DataExchangeCallbackStatus? status;
  final List<String> grantedPermissions;
  final List<String> deniedPermissions;
  final String? error;
  final String? errorDescription;

  static List<String> _splitPermissions(List<String>? rawValues) {
    if (rawValues == null || rawValues.isEmpty) return const <String>[];
    final parsed = <String>[];
    for (final entry in rawValues) {
      for (final part in entry.split(',')) {
        final trimmed = part.trim();
        if (trimmed.isNotEmpty) {
          parsed.add(trimmed);
        }
      }
    }
    return parsed;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeCallbackResult &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          listEquals(grantedPermissions, other.grantedPermissions) &&
          listEquals(deniedPermissions, other.deniedPermissions) &&
          error == other.error &&
          errorDescription == other.errorDescription;

  @override
  int get hashCode => Object.hash(
    status,
    hashList(grantedPermissions),
    hashList(deniedPermissions),
    error,
    errorDescription,
  );
}

/// Sealed result returned by `GET /data-exchange` and `POST /data-exchange`.
sealed class DataExchangeApprovalResponse {
  const DataExchangeApprovalResponse();
}

/// HTML approval page rendered when the user still needs to review permissions.
@immutable
final class DataExchangeApprovalPage extends DataExchangeApprovalResponse {
  /// Creates an HTML approval page response.
  const DataExchangeApprovalPage({required this.html});

  /// Rendered HTML markup returned with HTTP `200`.
  final String html;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeApprovalPage &&
          runtimeType == other.runtimeType &&
          html == other.html;

  @override
  int get hashCode => html.hashCode;
}

/// Redirect (`303 See Other`) response pointing to the app's callback URL.
@immutable
final class DataExchangeRedirect extends DataExchangeApprovalResponse {
  /// Creates a redirect response.
  const DataExchangeRedirect({
    required this.location,
    required this.callbackResult,
  });

  /// Target callback URI from the `Location` response header.
  final Uri location;

  /// Parsed status, granted/denied permissions, and error metadata.
  final DataExchangeCallbackResult callbackResult;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeRedirect &&
          runtimeType == other.runtimeType &&
          location == other.location &&
          callbackResult == other.callbackResult;

  @override
  int get hashCode => Object.hash(location, callbackResult);
}
