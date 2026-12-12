import '../../core/nano_service.dart';
import '../../core/youversion_exception.dart';
import '../../core/youversion_transport.dart';
import 'data_exchange_models.dart';

/// L1 Nano-Service interface for YouVersion Platform Data Exchange endpoints.
abstract interface class DataExchangeNanoService
    implements YouVersionNanoService {
  /// `POST /data-exchange/token` — Creates a single-use five-minute token for
  /// the `/data-exchange` browser approval flow.
  Future<DataExchangeToken> createToken({
    required List<String> requestedPermissions,
    String? bearerToken,
    String? appKey,
    String? appId,
  });

  /// `GET /data-exchange` — Fetches the HTML approval page (`200`) or
  /// pre-approved callback redirect (`303`).
  Future<DataExchangeApprovalResponse> getApprovalPage({
    required String token,
    String? appKey,
    String? appId,
  });

  /// `POST /data-exchange` — Completes the data exchange approval flow and
  /// returns the `303` callback redirect.
  Future<DataExchangeRedirect> completeApproval({
    String? token,
    String? bearerToken,
    String? appKey,
    String? appId,
  });
}

/// Default HTTP implementation of [DataExchangeNanoService].
final class HttpDataExchangeNanoService implements DataExchangeNanoService {
  /// Creates an [HttpDataExchangeNanoService] bound to a [YouVersionTransport].
  const HttpDataExchangeNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.data_exchange',
        resourceGroup: 'data exchange',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.publicOrToken,
        endpoints: const <String>[
          'POST /data-exchange/token',
          'GET /data-exchange',
          'POST /data-exchange',
        ],
        capabilities: const <String>[
          'token_creation',
          'approval_page',
          'approval_completion',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<DataExchangeToken> createToken({
    required List<String> requestedPermissions,
    String? bearerToken,
    String? appKey,
    String? appId,
  }) async {
    final payload = DataExchangeTokenCreateRequest(
      requestedPermissions: requestedPermissions,
    );
    final effectiveAppKey = appKey ?? _transport.config.appKey;
    final effectiveAppId = appId ?? _transport.config.appId;
    final json = await _transport.postJson(
      '/data-exchange/token',
      queryParameters: <String, Object?>{
        'x-yvp-app-key': effectiveAppKey,
        'x-yvp-app-id': effectiveAppId,
      },
      body: payload.toJson(),
      bearerToken: bearerToken,
      includeAppKeyHeader: true,
    );
    return DataExchangeToken.fromJson(json);
  }

  @override
  Future<DataExchangeApprovalResponse> getApprovalPage({
    required String token,
    String? appKey,
    String? appId,
  }) async {
    final effectiveAppKey = appKey ?? _transport.config.appKey;
    final effectiveAppId = appId ?? _transport.config.appId;
    final query = <String, Object?>{
      'token': token,
      'x-yvp-app-key': effectiveAppKey,
      'x-yvp-app-id': effectiveAppId,
    };
    final response = await _transport.sendRaw(
      method: 'GET',
      path: '/data-exchange',
      queryParameters: query,
      followRedirects: false,
      includeAppKeyHeader: false,
    );
    final uri = _transport.buildUri('/data-exchange', queryParameters: query);

    if (response.statusCode == 200) {
      return DataExchangeApprovalPage(html: response.body);
    }
    if (response.statusCode == 303) {
      return _parseRedirect(
        response.headers['location'],
        method: 'GET',
        uri: uri,
      );
    }
    throw YouVersionApiException.fromResponse(
      response,
      method: 'GET',
      uri: uri,
    );
  }

  @override
  Future<DataExchangeRedirect> completeApproval({
    String? token,
    String? bearerToken,
    String? appKey,
    String? appId,
  }) async {
    final effectiveAppKey = appKey ?? _transport.config.appKey;
    final effectiveAppId = appId ?? _transport.config.appId;
    final query = <String, Object?>{
      'token': token,
      'x-yvp-app-key': effectiveAppKey,
      'x-yvp-app-id': effectiveAppId,
    };
    final response = await _transport.sendRaw(
      method: 'POST',
      path: '/data-exchange',
      queryParameters: query,
      bearerToken: bearerToken,
      followRedirects: false,
      includeAppKeyHeader: false,
    );
    final uri = _transport.buildUri('/data-exchange', queryParameters: query);

    if (response.statusCode == 303) {
      return _parseRedirect(
        response.headers['location'],
        method: 'POST',
        uri: uri,
      );
    }
    throw YouVersionApiException.fromResponse(
      response,
      method: 'POST',
      uri: uri,
    );
  }

  DataExchangeRedirect _parseRedirect(
    String? rawLocation, {
    required String method,
    required Uri uri,
  }) {
    if (rawLocation == null || rawLocation.trim().isEmpty) {
      throw YouVersionApiException(
        statusCode: 303,
        code: 'missing_redirect_location',
        message:
            '303 redirect from $method ${uri.path} omitted Location header.',
        kind: YouVersionErrorKind.decoding,
        method: method,
        uri: uri,
      );
    }
    final parsed = Uri.parse(rawLocation.trim());
    return DataExchangeRedirect(
      location: parsed,
      callbackResult: DataExchangeCallbackResult.fromUri(parsed),
    );
  }
}
