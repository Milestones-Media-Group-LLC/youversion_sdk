import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'permissions_models.dart';

/// L1 Nano-Service interface for YouVersion Platform Permissions endpoints.
abstract interface class PermissionsNanoService
    implements YouVersionNanoService {
  /// `GET /v1/apps/{app_id}/permissions` — Lists permissions granted by the
  /// authenticated user to [appId].
  Future<AppPermissions> getAppPermissions(String appId, {String? bearerToken});
}

/// Default HTTP implementation of [PermissionsNanoService].
final class HttpPermissionsNanoService implements PermissionsNanoService {
  /// Creates an [HttpPermissionsNanoService] bound to a [YouVersionTransport].
  const HttpPermissionsNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.permissions',
        resourceGroup: 'permissions',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.userBearerRequired,
        endpoints: const <String>['GET /v1/apps/{app_id}/permissions'],
        capabilities: const <String>['get_app_permissions'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<AppPermissions> getAppPermissions(
    String appId, {
    String? bearerToken,
  }) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(appId);
    final json = await _transport.getJson(
      '/v1/apps/$encodedId/permissions',
      bearerToken: bearerToken,
    );
    return AppPermissions.fromJson(json);
  }
}
