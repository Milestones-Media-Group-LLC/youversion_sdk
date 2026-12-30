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

/// Sealed outcome extracted from a `/data-exchange` `303 See Other` redirect.
@immutable
sealed class DataExchangeCallbackResult {
  const DataExchangeCallbackResult();

  /// Parses the redirect [callbackUri] into its corresponding sealed outcome.
  factory DataExchangeCallbackResult.fromUri(Uri callbackUri) {
    final params = callbackUri.queryParametersAll;
    final rawStatus = _trimToNull(
      callbackUri.queryParameters['data_exchange_status'],
    );
    final rawError = _trimToNull(callbackUri.queryParameters['error']);
    final errorDesc = _trimToNull(
      callbackUri.queryParameters['error_description'],
    );
    return switch (DataExchangeCallbackStatus.tryParse(rawStatus)) {
      DataExchangeCallbackStatus.granted => DataExchangeCallbackGranted(
        grantedPermissions: _splitPermissions(params['granted_permissions']),
        deniedPermissions: _splitPermissions(params['denied_permissions']),
      ),
      DataExchangeCallbackStatus.cancelled =>
        const DataExchangeCallbackCancelled(),
      DataExchangeCallbackStatus.error => DataExchangeCallbackError(
        error: rawError ?? 'unknown_error',
        errorDescription: errorDesc,
      ),
      null =>
        rawError != null
            ? DataExchangeCallbackError(
                error: rawError,
                errorDescription: errorDesc,
              )
            : DataExchangeCallbackUnknown(rawStatus: rawStatus),
    };
  }

  /// Parsed status corresponding to this callback outcome, or `null` if unknown.
  DataExchangeCallbackStatus? get status;

  static String? _trimToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _splitPermissions(List<String>? rawValues) {
    if (rawValues == null || rawValues.isEmpty) return const <String>[];
    final parsed = <String>[];
    for (final entry in rawValues) {
      for (final part in entry.split(',')) {
        final trimmed = part.trim();
        if (trimmed.isNotEmpty) parsed.add(trimmed);
      }
    }
    return parsed;
  }
}

/// Callback outcome when the user approves data exchange (`granted`).
@immutable
final class DataExchangeCallbackGranted extends DataExchangeCallbackResult {
  /// Creates a granted callback outcome.
  DataExchangeCallbackGranted({
    List<String> grantedPermissions = const <String>[],
    List<String> deniedPermissions = const <String>[],
  }) : grantedPermissions = List<String>.unmodifiable(grantedPermissions),
       deniedPermissions = List<String>.unmodifiable(deniedPermissions);

  /// Permissions approved by the user.
  final List<String> grantedPermissions;

  /// Permissions explicitly declined by the user.
  final List<String> deniedPermissions;

  @override
  DataExchangeCallbackStatus get status => DataExchangeCallbackStatus.granted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeCallbackGranted &&
          runtimeType == other.runtimeType &&
          listEquals(grantedPermissions, other.grantedPermissions) &&
          listEquals(deniedPermissions, other.deniedPermissions);

  @override
  int get hashCode =>
      Object.hash(hashList(grantedPermissions), hashList(deniedPermissions));
}

/// Callback outcome when the user cancels consent (`cancelled`).
@immutable
final class DataExchangeCallbackCancelled extends DataExchangeCallbackResult {
  /// Creates a cancelled callback outcome.
  const DataExchangeCallbackCancelled();

  @override
  DataExchangeCallbackStatus get status => DataExchangeCallbackStatus.cancelled;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeCallbackCancelled &&
          runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Callback outcome when the authorization flow returns an `error`.
@immutable
final class DataExchangeCallbackError extends DataExchangeCallbackResult {
  /// Creates an error callback outcome.
  const DataExchangeCallbackError({required this.error, this.errorDescription});

  /// Machine-readable error identifier returned in the `error` query param.
  final String error;

  /// Human-readable error detail returned in `error_description`, if any.
  final String? errorDescription;

  @override
  DataExchangeCallbackStatus get status => DataExchangeCallbackStatus.error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeCallbackError &&
          runtimeType == other.runtimeType &&
          error == other.error &&
          errorDescription == other.errorDescription;

  @override
  int get hashCode => Object.hash(error, errorDescription);
}

/// Fallback outcome when `data_exchange_status` is missing or unrecognized.
@immutable
final class DataExchangeCallbackUnknown extends DataExchangeCallbackResult {
  /// Creates an unknown callback outcome preserving [rawStatus].
  const DataExchangeCallbackUnknown({this.rawStatus});

  /// Raw `data_exchange_status` query string, when present.
  final String? rawStatus;

  @override
  DataExchangeCallbackStatus? get status => null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataExchangeCallbackUnknown &&
          runtimeType == other.runtimeType &&
          rawStatus == other.rawStatus;

  @override
  int get hashCode => rawStatus.hashCode;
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
