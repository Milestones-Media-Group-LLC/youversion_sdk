import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'apps_models.dart';

/// L1 Nano-Service interface for YouVersion Platform Apps endpoints.
abstract interface class AppsNanoService implements YouVersionNanoService {
  /// `GET /v1/apps/{app_id}` — Retrieves details for a specific app.
  Future<AppSummary> getApp(String appId);
}

/// Default HTTP implementation of [AppsNanoService].
final class HttpAppsNanoService implements AppsNanoService {
  /// Creates an [HttpAppsNanoService] bound to a [YouVersionTransport].
  const HttpAppsNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.apps',
        resourceGroup: 'apps',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>['GET /v1/apps/{app_id}'],
        capabilities: const <String>['get_app'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<AppSummary> getApp(String appId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(appId);
    final json = await _transport.getJson('/v1/apps/$encodedId');
    return AppSummary.fromJson(json);
  }
}
